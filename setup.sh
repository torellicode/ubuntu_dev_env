#!/bin/bash

# ============================================================================
# Rails Remote Development Environment Setup
# ============================================================================
# Configures a secure, optimized Rails development environment
# For remote development via SSH (IDE/editor agnostic)
# Version: 2.0
# ============================================================================

set -euo pipefail

VERBOSE=false
if [[ "${1:-}" == "-v" ]] || [[ "${1:-}" == "--verbose" ]]; then
    VERBOSE=true
    set -x
fi

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

SUCCESS_COUNT=0

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; ((SUCCESS_COUNT++)); }
log_skip() { echo -e "${YELLOW}[SKIP]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

show_spinner() {
    local pid=$1 message=$2 spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' i=0
    
    [[ "$VERBOSE" == "true" ]] && { wait $pid 2>/dev/null || true; return 0; }
    
    while kill -0 $pid 2>/dev/null; do
        printf "\r${BLUE}[${spin:$((i++ % 10)):1}]${NC} $message "
        sleep 0.1
    done
    wait $pid 2>/dev/null || true
    printf "\r${GREEN}[✓]${NC} $message\n"
}

get_latest_github_release() {
    curl -s "https://api.github.com/repos/$1/releases/latest" 2>/dev/null | grep '"tag_name"' | sed -E 's/.*"v?([^"]+)".*/\1/' | head -1 || echo "$2"
}

get_latest_ruby() {
    curl -s https://www.ruby-lang.org/en/downloads/ 2>/dev/null | grep -oP 'Ruby \K[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "3.3.6"
}

get_latest_node() {
    curl -s https://nodejs.org/dist/index.json 2>/dev/null | grep -oP '"version":"v\K[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "22.12.0"
}

get_latest_rails() {
    curl -s https://rubygems.org/api/v1/gems/rails.json 2>/dev/null | grep -oP '"version":"\K[^"]+' | head -1 || echo "8.0.1"
}

get_latest_asdf() {
    get_latest_github_release "asdf-vm/asdf" "0.14.1"
}

# ============================================================================
# Security Hardening
# ============================================================================

apply_security_hardening() {
    log_info "Applying security hardening..."
    
    # UFW firewall (allow SSH, deny all else by default)
    if command -v ufw &>/dev/null; then
        if ! sudo ufw status | grep -q "Status: active"; then
            sudo ufw default deny incoming >/dev/null 2>&1
            sudo ufw default allow outgoing >/dev/null 2>&1
            sudo ufw allow ssh >/dev/null 2>&1
            echo "y" | sudo ufw enable >/dev/null 2>&1
            log_success "Firewall enabled (SSH only)"
        else
            log_skip "Firewall already active"
        fi
    fi
    
    # Automatic security updates
    if ! dpkg -l | grep -q "^ii  unattended-upgrades"; then
        sudo apt-get install -yq unattended-upgrades >/dev/null 2>&1
        log_success "Automatic security updates enabled"
    else
        log_skip "Automatic updates configured"
    fi
    
    # Disable root login via SSH (if not already disabled)
    if sudo grep -q "^PermitRootLogin yes" /etc/ssh/sshd_config 2>/dev/null; then
        sudo sed -i 's/^PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
        sudo systemctl reload sshd 2>/dev/null || true
        log_success "Root SSH login disabled"
    else
        log_skip "Root SSH login already disabled"
    fi
    
    # Set restrictive umask
    if ! grep -q "^umask 027" "$HOME/.bashrc" 2>/dev/null; then
        echo "umask 027" >> "$HOME/.bashrc"
        echo "umask 027" >> "$HOME/.zshrc" 2>/dev/null || true
        log_success "Secure umask configured"
    else
        log_skip "Secure umask already set"
    fi
}

# ============================================================================
# Performance Optimizations
# ============================================================================

apply_performance_optimizations() {
    log_info "Applying performance optimizations..."
    
    # Increase file descriptor limits
    if ! grep -q "* soft nofile 65536" /etc/security/limits.conf 2>/dev/null; then
        echo "* soft nofile 65536" | sudo tee -a /etc/security/limits.conf >/dev/null
        echo "* hard nofile 65536" | sudo tee -a /etc/security/limits.conf >/dev/null
        log_success "File descriptor limits increased"
    else
        log_skip "File descriptor limits already configured"
    fi
    
    # Configure sysctl for better network performance
    local sysctl_conf="/etc/sysctl.d/99-rails-performance.conf"
    if [[ ! -f "$sysctl_conf" ]]; then
        sudo tee "$sysctl_conf" >/dev/null << 'EOF'
# Network performance optimizations
net.core.somaxconn = 4096
net.ipv4.tcp_max_syn_backlog = 8192
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_fin_timeout = 30
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_keepalive_intvl = 15

# Memory management
vm.swappiness = 10
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5
EOF
        sudo sysctl -p "$sysctl_conf" >/dev/null 2>&1
        log_success "Network/memory optimizations applied"
    else
        log_skip "Performance optimizations already configured"
    fi
    
    # Configure Ruby GC for better performance
    local ruby_env="$HOME/.ruby_env"
    if [[ ! -f "$ruby_env" ]]; then
        cat > "$ruby_env" << 'EOF'
# Ruby performance environment variables
export RUBY_GC_HEAP_INIT_SLOTS=1000000
export RUBY_GC_HEAP_FREE_SLOTS=500000
export RUBY_GC_HEAP_GROWTH_FACTOR=1.1
export RUBY_GC_HEAP_GROWTH_MAX_SLOTS=100000
export RUBY_GC_MALLOC_LIMIT=90000000
export RUBY_GC_MALLOC_LIMIT_MAX=90000000
EOF
        echo "source $HOME/.ruby_env" >> "$HOME/.bashrc"
        echo "source $HOME/.ruby_env" >> "$HOME/.zshrc" 2>/dev/null || true
        log_success "Ruby GC optimizations configured"
    else
        log_skip "Ruby GC already optimized"
    fi
}

# ============================================================================
# Installation Functions
# ============================================================================

update_system() {
    log_info "Updating system..."
    sudo -v
    
    sudo apt-get update -qq 2>&1 &
    show_spinner $! "Refreshing packages"
    
    local up=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
    if [[ $up -gt 0 ]]; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq 2>&1 &
        show_spinner $! "Upgrading $up packages"
        log_success "System upgraded"
    else
        log_skip "System up to date"
    fi
}

install_essential_packages() {
    local pkgs=(build-essential git curl wget zsh libssl-dev libreadline-dev zlib1g-dev libyaml-dev libncurses-dev libffi-dev libgdbm-dev libsqlite3-dev libxml2-dev libxslt1-dev libcurl4-openssl-dev ufw)
    
    local missing=()
    for p in "${pkgs[@]}"; do
        dpkg -l | grep -q "^ii  $p " 2>/dev/null || missing+=("$p")
    done
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq "${missing[@]}" 2>&1 &
        show_spinner $! "Installing ${#missing[@]} essential packages"
        log_success "Essential packages installed"
    else
        log_skip "Essential packages installed"
    fi
}

setup_docker() {
    if command -v docker &>/dev/null; then
        log_skip "Docker installed"
    else
        curl -fsSL https://get.docker.com | sh >/dev/null 2>&1 &
        show_spinner $! "Installing Docker"
        log_success "Docker installed"
    fi
    
    groups | grep -q docker || sudo usermod -aG docker "$USER"
    sudo systemctl is-active --quiet docker 2>/dev/null || sudo systemctl enable docker --now >/dev/null 2>&1
}

install_asdf() {
    local ver=$(get_latest_asdf)
    
    if [[ -d "$HOME/.asdf" ]]; then
        log_skip "asdf exists"
    else
        git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$ver" >/dev/null 2>&1 &
        show_spinner $! "Installing asdf $ver"
        log_success "asdf installed"
    fi
    
    # Critical: Add to both bash and zsh configs
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        if [[ -f "$rc" ]] && ! grep -q "asdf.sh" "$rc"; then
            {
                echo ''
                echo '# asdf version manager'
                echo '. "$HOME/.asdf/asdf.sh"'
                echo '. "$HOME/.asdf/completions/asdf.bash" 2>/dev/null || true'
            } >> "$rc"
        fi
    done
    
    # Source for current session
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    # Add plugins
    for p in ruby nodejs postgres redis; do
        asdf plugin list 2>/dev/null | grep -q "^$p$" || asdf plugin add "$p" >/dev/null 2>&1
    done
}

install_cli_tools() {
    # eza
    if ! command -v eza &>/dev/null; then
        wget -qO- "https://github.com/eza-community/eza/releases/latest/download/eza_x86_64-unknown-linux-gnu.tar.gz" 2>/dev/null | sudo tar xz -C /usr/local/bin 2>/dev/null &
        show_spinner $! "Installing eza"
        log_success "eza installed"
    fi
    
    # btop
    if ! command -v btop &>/dev/null; then
        sudo apt-get install -yq btop 2>&1 &
        show_spinner $! "Installing btop"
        log_success "btop installed"
    fi
    
    # lazygit
    if ! command -v lazygit &>/dev/null; then
        local lv=$(get_latest_github_release "jesseduffield/lazygit" "0.44.1")
        curl -sLo /tmp/lg.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${lv}/lazygit_${lv}_Linux_x86_64.tar.gz" 2>/dev/null
        sudo tar xf /tmp/lg.tar.gz -C /usr/local/bin lazygit 2>/dev/null
        rm /tmp/lg.tar.gz &
        show_spinner $! "Installing lazygit"
        log_success "lazygit installed"
    fi
    
    # zoxide
    if ! command -v zoxide &>/dev/null; then
        curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh 2>/dev/null | sh >/dev/null 2>&1 &
        show_spinner $! "Installing zoxide"
        
        for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
            [[ -f "$rc" ]] && ! grep -q 'zoxide init' "$rc" && echo 'eval "$(zoxide init zsh)"' >> "$rc"
        done
        log_success "zoxide installed"
    fi
    
    # starship
    if ! command -v starship &>/dev/null; then
        curl -sS https://starship.rs/install.sh 2>/dev/null | sh -s -- -y >/dev/null 2>&1 &
        show_spinner $! "Installing starship"
        log_success "starship installed"
    fi
}

setup_zsh() {
    if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >/dev/null 2>&1 &
        show_spinner $! "Installing Oh My Zsh"
        log_success "Oh My Zsh installed"
    fi
    
    local zc="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    
    if [[ ! -d "$zc/plugins/zsh-autosuggestions" ]]; then
        git clone https://github.com/zsh-users/zsh-autosuggestions "$zc/plugins/zsh-autosuggestions" >/dev/null 2>&1
        log_success "zsh-autosuggestions installed"
    fi
    
    if [[ ! -d "$zc/plugins/zsh-syntax-highlighting" ]]; then
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$zc/plugins/zsh-syntax-highlighting" >/dev/null 2>&1
        log_success "zsh-syntax-highlighting installed"
    fi
    
    # Set zsh as default
    if [[ "$SHELL" != */zsh ]] && command -v chsh &>/dev/null; then
        sudo chsh -s "$(which zsh)" "$USER" 2>/dev/null && log_success "Zsh set as default" || log_warn "Run: chsh -s $(which zsh)"
    fi
}

install_ruby() {
    local ver=$(get_latest_ruby)
    
    # Ensure asdf is available
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list ruby 2>/dev/null | grep -q "$ver"; then
        log_skip "Ruby $ver installed"
    else
        log_info "Installing Ruby $ver (5-10 min)..."
        asdf install ruby "$ver" 2>&1 >/dev/null &
        local pid=$! p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Compiling:${NC} $p"; sleep 2
        done
        echo ""
        asdf global ruby "$ver" 2>/dev/null
        asdf reshim ruby
        log_success "Ruby $ver installed"
    fi
}

install_nodejs() {
    local ver=$(get_latest_node)
    
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list nodejs 2>/dev/null | grep -q "$ver"; then
        log_skip "Node.js $ver installed"
    else
        log_info "Installing Node.js $ver..."
        asdf install nodejs "$ver" 2>&1 >/dev/null &
        local pid=$! p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Downloading:${NC} $p"; sleep 2
        done
        echo ""
        asdf global nodejs "$ver" 2>/dev/null
        asdf reshim nodejs
        log_success "Node.js $ver installed"
    fi
}

install_rails() {
    local ver=$(get_latest_rails)
    
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    gem list bundler -i >/dev/null 2>&1 || { gem install bundler --no-document >/dev/null 2>&1; log_success "Bundler installed"; }
    
    if gem list rails -i --version "$ver" >/dev/null 2>&1; then
        log_skip "Rails $ver installed"
    else
        log_info "Installing Rails $ver (1-2 min)..."
        gem install rails -v "$ver" --no-document 2>&1 >/dev/null &
        local pid=$! p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 100 ]] && p="."; echo -ne "\r  ${CYAN}Installing:${NC} $p"; sleep 1
        done
        echo ""
        asdf reshim ruby
        log_success "Rails $ver installed"
    fi
}

# ============================================================================
# Main
# ============================================================================

main() {
    clear
    cat << 'EOF'
╔════════════════════════════════════════╗
║  Rails Remote Development Environment  ║
║  Secure • Optimized • Latest Versions  ║
╚════════════════════════════════════════╝
EOF
    
    [[ "$VERBOSE" == "true" ]] && echo -e "${YELLOW}[DEBUG MODE]${NC}\n"
    
    log_info "Fetching latest versions..."
    local R=$(get_latest_ruby) N=$(get_latest_node) A=$(get_latest_asdf)
    log_info "Targets: asdf $A | Ruby $R | Node $N"
    echo ""
    
    update_system
    install_essential_packages
    apply_security_hardening
    apply_performance_optimizations
    setup_docker
    install_asdf
    install_cli_tools
    setup_zsh
    install_ruby
    install_nodejs
    install_rails
    
    echo ""
    cat << 'EOF'
╔════════════════════════════════════════╗
║         Setup Complete! ✓              ║
╚════════════════════════════════════════╝
EOF
    
    # Source asdf for verification
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    log_info "Installed Versions:"
    echo "  asdf:   $(asdf version 2>/dev/null | head -n1 || echo 'Restart shell to activate')"
    echo "  Ruby:   $(ruby -v 2>/dev/null | awk '{print $2}' || echo 'Restart shell to activate')"
    echo "  Node:   $(node -v 2>/dev/null || echo 'Restart shell to activate')"
    echo "  Rails:  $(rails -v 2>/dev/null || echo 'Restart shell to activate')"
    echo "  Docker: $(docker --version 2>/dev/null | awk '{print $3}' | sed 's/,//' || echo 'Installed')"
    echo ""
    echo "SUCCESSES: $SUCCESS_COUNT"
    echo ""
    
    cat << 'EOF'
╔════════════════════════════════════════╗
║          IMPORTANT: Next Steps         ║
╚════════════════════════════════════════╝

1. LOGOUT and LOGIN again (or reconnect SSH)
   This activates zsh and loads asdf

2. Verify installation:
   $ ruby -v
   $ rails -v
   $ node -v

3. Start developing!
   $ rails new myapp
   $ cd myapp && bin/dev

Security: Firewall enabled, root login disabled
Performance: GC optimized, network tuned
EOF
    
    log_success "Complete! Please logout/login to activate."
}

main "$@"
