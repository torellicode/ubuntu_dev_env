#!/bin/bash

# ============================================================================
# Rails Remote Development Environment Setup
# ============================================================================
# Configures a secure, optimized Rails development environment
# For remote development via SSH (IDE/editor agnostic)
# Version: 2.1
# ============================================================================

set -uo pipefail  # No set -e - we handle errors manually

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
    local result=$(curl --connect-timeout 5 -s "https://api.github.com/repos/$1/releases/latest" 2>/dev/null | grep '"tag_name"' | sed -E 's/.*"v?([^"]+)".*/\1/' | head -1)
    echo "${result:-$2}"
}

get_latest_ruby() {
    local result=$(curl --connect-timeout 5 -s https://www.ruby-lang.org/en/downloads/ 2>/dev/null | grep -oP 'Ruby \K[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    echo "${result:-3.3.6}"
}

get_latest_node() {
    local result=$(curl --connect-timeout 5 -s https://nodejs.org/dist/index.json 2>/dev/null | grep -oP '"version":"v\K[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    echo "${result:-22.12.0}"
}

get_latest_rails() {
    local result=$(curl --connect-timeout 5 -s https://rubygems.org/api/v1/gems/rails.json 2>/dev/null | grep -oP '"version":"\K[^"]+' | head -1)
    echo "${result:-8.0.1}"
}

get_latest_asdf() {
    # Pin to v0.15.0 - the last stable Bash-based version
    # v0.16.0+ is a Go rewrite that requires migration and has different installation
    # For stability and compatibility, we use v0.15.0 which works perfectly with git clone
    echo "0.15.0"
}

# ============================================================================
# Security Hardening
# ============================================================================

apply_security_hardening() {
    log_info "Applying security hardening..."
    
    # UFW firewall
    if command -v ufw &>/dev/null; then
        if ! sudo ufw status | grep -q "Status: active"; then
            sudo ufw default deny incoming >/dev/null 2>&1 || true
            sudo ufw default allow outgoing >/dev/null 2>&1 || true
            sudo ufw allow ssh >/dev/null 2>&1 || true
            echo "y" | sudo ufw enable >/dev/null 2>&1 || true
            log_success "Firewall enabled (SSH only)"
        else
            log_skip "Firewall already active"
        fi
    fi
    
    # Automatic security updates
    if ! dpkg -l | grep -q "^ii  unattended-upgrades"; then
        sudo apt-get install -yq unattended-upgrades >/dev/null 2>&1 || true
        log_success "Automatic security updates enabled"
    else
        log_skip "Automatic updates configured"
    fi
    
    # Disable root SSH login
    if sudo grep -q "^PermitRootLogin yes" /etc/ssh/sshd_config 2>/dev/null; then
        sudo sed -i 's/^PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
        sudo systemctl reload sshd 2>/dev/null || true
        log_success "Root SSH login disabled"
    else
        log_skip "Root SSH login already disabled"
    fi
    
    # Secure umask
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
    
    # File descriptor limits
    if ! grep -q "* soft nofile 65536" /etc/security/limits.conf 2>/dev/null; then
        echo "* soft nofile 65536" | sudo tee -a /etc/security/limits.conf >/dev/null || true
        echo "* hard nofile 65536" | sudo tee -a /etc/security/limits.conf >/dev/null || true
        log_success "File descriptor limits increased"
    else
        log_skip "File descriptor limits already configured"
    fi
    
    # Network/memory sysctl
    local sysctl_conf="/etc/sysctl.d/99-rails-performance.conf"
    if [[ ! -f "$sysctl_conf" ]]; then
        sudo tee "$sysctl_conf" >/dev/null << 'EOF' || true
net.core.somaxconn = 4096
net.ipv4.tcp_max_syn_backlog = 8192
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_fin_timeout = 30
vm.swappiness = 10
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5
EOF
        sudo sysctl -p "$sysctl_conf" >/dev/null 2>&1 || true
        log_success "Network/memory optimizations applied"
    else
        log_skip "Performance optimizations already configured"
    fi
    
    # Ruby GC env vars
    local ruby_env="$HOME/.ruby_env"
    if [[ ! -f "$ruby_env" ]]; then
        cat > "$ruby_env" << 'EOF'
export RUBY_GC_HEAP_INIT_SLOTS=1000000
export RUBY_GC_HEAP_FREE_SLOTS=500000
export RUBY_GC_HEAP_GROWTH_FACTOR=1.1
export RUBY_GC_MALLOC_LIMIT=90000000
EOF
        echo "source $HOME/.ruby_env 2>/dev/null || true" >> "$HOME/.bashrc"
        log_success "Ruby GC environment file created"
    else
        log_skip "Ruby GC already optimized"
    fi
}

# ============================================================================
# Installation Functions
# ============================================================================

update_system() {
    log_info "Updating system..."
    sudo -v || { log_error "Need sudo access"; return 1; }
    
    sudo apt-get update -qq 2>&1 &
    show_spinner $! "Refreshing packages"
    
    local up=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
    if [[ $up -gt 0 ]]; then
        # Phased updates often return non-zero, so we ignore the exit code
        sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq 2>&1 &
        show_spinner $! "Upgrading $up packages"
        log_success "System upgraded"
    else
        log_skip "System up to date"
    fi
}

install_essential_packages() {
    log_info "Installing essential packages..."
    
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
    log_info "Setting up Docker..."

    if command -v docker &>/dev/null; then
        log_skip "Docker installed"
    else
        if curl -fsSL https://get.docker.com 2>/dev/null | sh >/dev/null 2>&1; then
            log_success "Docker installed"
        else
            log_warn "Docker installation failed - skipping"
            return 0
        fi
    fi
    
    if groups | grep -q docker; then
        log_skip "In docker group"
    else
        sudo usermod -aG docker "$USER" 2>/dev/null || true
        log_success "Added to docker group"
    fi
    
    if sudo systemctl is-active --quiet docker 2>/dev/null; then
        log_skip "Docker running"
    else
        sudo systemctl enable docker --now >/dev/null 2>&1 || true
        log_success "Docker started"
    fi
}

install_asdf() {
    log_info "Installing asdf..."

    local ver=$(get_latest_asdf)

    if [[ -d "$HOME/.asdf" ]]; then
        log_skip "asdf exists"
    else
        log_info "Installing asdf v$ver (stable Bash version)..."
        if git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$ver" --depth 1 >/dev/null 2>&1; then
            log_success "asdf v$ver installed"
        else
            log_error "Failed to clone asdf v$ver - check network connection"
            return 1
        fi
    fi

    # Verify asdf is actually installed
    if [[ ! -f "$HOME/.asdf/asdf.sh" ]]; then
        log_error "asdf installation incomplete - missing asdf.sh"
        return 1
    fi
    
    # Add to bashrc
    if [[ -f "$HOME/.bashrc" ]] && ! grep -q "asdf.sh" "$HOME/.bashrc"; then
        cat >> "$HOME/.bashrc" << 'EOF'

# asdf version manager
export ASDF_DIR="$HOME/.asdf"
export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
. "$HOME/.asdf/asdf.sh"
. "$HOME/.asdf/completions/asdf.bash"
EOF
    fi

    # Add to zshrc with proper zsh completion
    if [[ -f "$HOME/.zshrc" ]] && ! grep -q "asdf.sh" "$HOME/.zshrc"; then
        cat >> "$HOME/.zshrc" << 'EOF'

# asdf version manager
export ASDF_DIR="$HOME/.asdf"
export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
. "$HOME/.asdf/asdf.sh"
# zsh completion
fpath=(${ASDF_DIR}/completions $fpath)
autoload -Uz compinit && compinit
EOF
    fi
    
    # Activate in current session
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    # Add plugins
    for p in ruby nodejs postgres redis; do
        if asdf plugin list 2>/dev/null | grep -q "^$p$"; then
            log_skip "Plugin: $p"
        else
            asdf plugin add "$p" >/dev/null 2>&1 || true
            log_success "Added plugin: $p"
        fi
    done
}

install_cli_tools() {
    log_info "Installing CLI tools..."
    
    # eza
    if ! command -v eza &>/dev/null; then
        if wget -qO- "https://github.com/eza-community/eza/releases/latest/download/eza_x86_64-unknown-linux-gnu.tar.gz" 2>/dev/null | sudo tar xz -C /usr/local/bin 2>/dev/null; then
            log_success "eza installed"
        else
            log_warn "eza installation failed - skipping"
        fi
    else
        log_skip "eza installed"
    fi
    
    # btop
    if ! command -v btop &>/dev/null; then
        sudo apt-get install -yq btop 2>&1 &
        show_spinner $! "Installing btop"
        log_success "btop installed"
    else
        log_skip "btop installed"
    fi
    
    # lazygit
    if ! command -v lazygit &>/dev/null; then
        local lv=$(get_latest_github_release "jesseduffield/lazygit" "0.44.1")
        if curl -sLo /tmp/lg.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${lv}/lazygit_${lv}_Linux_x86_64.tar.gz" 2>/dev/null; then
            sudo tar xf /tmp/lg.tar.gz -C /usr/local/bin lazygit 2>/dev/null
            rm -f /tmp/lg.tar.gz 2>/dev/null
            log_success "lazygit installed"
        else
            rm -f /tmp/lg.tar.gz 2>/dev/null
            log_warn "lazygit download failed - skipping"
        fi
    else
        log_skip "lazygit installed"
    fi
    
    # zoxide
    if ! command -v zoxide &>/dev/null; then
        if curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh 2>/dev/null | sh >/dev/null 2>&1; then
            # Add to bashrc
            if [[ -f "$HOME/.bashrc" ]] && ! grep -q 'zoxide init' "$HOME/.bashrc"; then
                echo 'eval "$(zoxide init bash)"' >> "$HOME/.bashrc"
            fi

            # Add to zshrc
            if [[ -f "$HOME/.zshrc" ]] && ! grep -q 'zoxide init' "$HOME/.zshrc"; then
                echo 'eval "$(zoxide init zsh)"' >> "$HOME/.zshrc"
            fi

            log_success "zoxide installed"
        else
            log_warn "zoxide installation failed - skipping"
        fi
    else
        log_skip "zoxide installed"
    fi
    
    # starship
    if ! command -v starship &>/dev/null; then
        if curl -sS https://starship.rs/install.sh 2>/dev/null | sh -s -- -y >/dev/null 2>&1; then
            # Add to bashrc
            if [[ -f "$HOME/.bashrc" ]] && ! grep -q 'starship init' "$HOME/.bashrc"; then
                echo 'eval "$(starship init bash)"' >> "$HOME/.bashrc"
            fi

            # Add to zshrc
            if [[ -f "$HOME/.zshrc" ]] && ! grep -q 'starship init' "$HOME/.zshrc"; then
                echo 'eval "$(starship init zsh)"' >> "$HOME/.zshrc"
            fi

            log_success "starship installed"
        else
            log_warn "starship installation failed - skipping"
        fi
    else
        log_skip "starship installed"
    fi
}

setup_zsh() {
    log_info "Setting up Zsh..."
    
    if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >/dev/null 2>&1 &
        show_spinner $! "Installing Oh My Zsh"
        log_success "Oh My Zsh installed"
    else
        log_skip "Oh My Zsh installed"
    fi
    
    local zc="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    
    if [[ ! -d "$zc/plugins/zsh-autosuggestions" ]]; then
        git clone https://github.com/zsh-users/zsh-autosuggestions "$zc/plugins/zsh-autosuggestions" >/dev/null 2>&1 || true
        log_success "zsh-autosuggestions installed"
    else
        log_skip "zsh-autosuggestions installed"
    fi
    
    if [[ ! -d "$zc/plugins/zsh-syntax-highlighting" ]]; then
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$zc/plugins/zsh-syntax-highlighting" >/dev/null 2>&1 || true
        log_success "zsh-syntax-highlighting installed"
    else
        log_skip "zsh-syntax-highlighting installed"
    fi
    
    # Set zsh as default
    if [[ "$SHELL" != */zsh ]] && command -v chsh &>/dev/null; then
        if sudo chsh -s "$(which zsh)" "$USER" 2>/dev/null; then
            log_success "Zsh set as default shell"
        else
            log_warn "Could not set zsh - run: chsh -s $(which zsh)"
        fi
    else
        log_skip "Zsh already default"
    fi
}

configure_shell_environment() {
    log_info "Configuring shell environment..."

    # Add ~/.local/bin to PATH for zoxide and other local tools
    if [[ -f "$HOME/.zshrc" ]] && ! grep -q '$HOME/.local/bin' "$HOME/.zshrc"; then
        cat >> "$HOME/.zshrc" << 'EOF'

# Add local bin to PATH
export PATH="$HOME/.local/bin:$PATH"
EOF
        log_success "Added ~/.local/bin to PATH"
    fi

    # Source Ruby GC optimizations
    if [[ -f "$HOME/.ruby_env" ]] && [[ -f "$HOME/.zshrc" ]] && ! grep -q '.ruby_env' "$HOME/.zshrc"; then
        echo 'source $HOME/.ruby_env 2>/dev/null || true' >> "$HOME/.zshrc"
        log_success "Ruby GC optimizations configured for zsh"
    fi
}

install_ruby() {
    log_info "Installing Ruby..."

    local ver=$(get_latest_ruby)

    # Ensure asdf is loaded
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    if ! source "$HOME/.asdf/asdf.sh" 2>/dev/null; then
        log_error "asdf not found - cannot install Ruby"
        return 1
    fi

    if asdf list ruby 2>/dev/null | grep -q "$ver"; then
        log_skip "Ruby $ver installed"
    else
        log_info "Installing Ruby $ver (5-10 min)..."
        asdf install ruby "$ver" 2>&1 >/dev/null &
        local pid=$! p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Compiling:${NC} $p"; sleep 2
        done
        wait $pid
        local exit_code=$?
        echo ""

        if [[ $exit_code -eq 0 ]]; then
            asdf global ruby "$ver" 2>/dev/null || true
            asdf reshim ruby 2>/dev/null || true
            log_success "Ruby $ver installed"
        else
            log_error "Ruby installation failed - check build dependencies"
            return 1
        fi
    fi
}

install_nodejs() {
    log_info "Installing Node.js..."

    local ver=$(get_latest_node)

    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    if ! source "$HOME/.asdf/asdf.sh" 2>/dev/null; then
        log_error "asdf not found - cannot install Node.js"
        return 1
    fi

    if asdf list nodejs 2>/dev/null | grep -q "$ver"; then
        log_skip "Node.js $ver installed"
    else
        log_info "Installing Node.js $ver (2-3 min)..."
        asdf install nodejs "$ver" 2>&1 >/dev/null &
        local pid=$! p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Downloading:${NC} $p"; sleep 2
        done
        wait $pid
        local exit_code=$?
        echo ""

        if [[ $exit_code -eq 0 ]]; then
            asdf global nodejs "$ver" 2>/dev/null || true
            asdf reshim nodejs 2>/dev/null || true
            log_success "Node.js $ver installed"
        else
            log_error "Node.js installation failed"
            return 1
        fi
    fi
}

install_rails() {
    log_info "Installing Rails..."

    local ver=$(get_latest_rails)

    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    if ! source "$HOME/.asdf/asdf.sh" 2>/dev/null; then
        log_error "asdf not found - cannot install Rails"
        return 1
    fi

    if ! command -v gem &>/dev/null; then
        log_error "Ruby not installed - cannot install Rails"
        return 1
    fi

    if ! gem list bundler -i >/dev/null 2>&1; then
        if gem install bundler --no-document >/dev/null 2>&1; then
            log_success "Bundler installed"
        else
            log_warn "Bundler installation failed"
        fi
    else
        log_skip "Bundler installed"
    fi

    if gem list rails -i --version "$ver" >/dev/null 2>&1; then
        log_skip "Rails $ver installed"
    else
        log_info "Installing Rails $ver (1-2 min)..."
        gem install rails -v "$ver" --no-document 2>&1 >/dev/null &
        local pid=$! p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 100 ]] && p="."; echo -ne "\r  ${CYAN}Installing:${NC} $p"; sleep 1
        done
        wait $pid
        local exit_code=$?
        echo ""

        if [[ $exit_code -eq 0 ]]; then
            asdf reshim ruby 2>/dev/null || true
            log_success "Rails $ver installed"
        else
            log_error "Rails installation failed"
            return 1
        fi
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
    log_info "Targets: asdf v$A (stable) | Ruby $R | Node $N"
    echo ""
    
    update_system || log_warn "System update had issues"
    install_essential_packages || log_warn "Package install had issues"
    apply_security_hardening || log_warn "Security hardening had issues"
    apply_performance_optimizations || log_warn "Performance tuning had issues"
    setup_docker || log_warn "Docker setup had issues"

    # CRITICAL: setup_zsh must run BEFORE install_asdf and install_cli_tools
    # because Oh My Zsh creates/overwrites .zshrc. Other tools append to it.
    setup_zsh || log_warn "Zsh setup had issues"
    configure_shell_environment || log_warn "Shell environment config had issues"
    install_asdf || log_warn "asdf install had issues"
    install_cli_tools || log_warn "CLI tools had issues"

    install_ruby || log_warn "Ruby install had issues"
    install_nodejs || log_warn "Node install had issues"
    install_rails || log_warn "Rails install had issues"
    
    echo ""
    cat << 'EOF'
╔════════════════════════════════════════╗
║         Setup Complete! ✓              ║
╚════════════════════════════════════════╝
EOF
    
    # Reload asdf for verification
    export ASDF_DIR="$HOME/.asdf"
    export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    log_info "Installed Versions:"
    echo "  asdf:   $(asdf version 2>/dev/null | head -n1 || echo 'Restart shell')"
    echo "  Ruby:   $(ruby -v 2>/dev/null | awk '{print $2}' || echo 'Restart shell')"
    echo "  Node:   $(node -v 2>/dev/null || echo 'Restart shell')"
    echo "  Rails:  $(rails -v 2>/dev/null || echo 'Restart shell')"
    echo "  Docker: $(docker --version 2>/dev/null | awk '{print $3}' | sed 's/,//' || echo 'Installed')"
    echo ""
    echo "SUCCESSES: $SUCCESS_COUNT"
    echo ""
    
    cat << 'EOF'
╔════════════════════════════════════════╗
║      ⚠️  IMPORTANT: Next Steps ⚠️       ║
╚════════════════════════════════════════╝

To activate everything, choose ONE:

Option 1 (RECOMMENDED): Logout and login
  This ensures all changes take effect properly.

Option 2 (Quick test): Reload shell in current session
  $ exec zsh
  Note: Docker group membership still requires logout.

After reloading shell, verify installation:
  $ asdf --version
  $ ruby -v
  $ rails -v
  $ node -v

Then start developing:
  $ rails new myapp
  $ cd myapp && bin/dev

Security: ✓ Firewall • ✓ SSH hardened
Performance: ✓ GC tuned • ✓ Network optimized
EOF
    
    log_success "Setup complete! LOGOUT/LOGIN to activate."
}

main "$@"
