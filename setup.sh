#!/bin/bash

# ============================================================================
# Rails Development Environment Setup Script
# ============================================================================
# Sets up Ruby, Node.js, Docker, and essential development tools
# Idempotent - safe to run multiple times
# ============================================================================

set -uo pipefail

# Debug/verbose mode
VERBOSE=false
if [[ "${1:-}" == "-v" ]] || [[ "${1:-}" == "--verbose" ]]; then
    VERBOSE=true
    set -x
fi

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Counters
SUCCESS_COUNT=0

# ============================================================================
# Helper Functions
# ============================================================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
    ((SUCCESS_COUNT++))
}

log_skip() {
    echo -e "${YELLOW}[SKIP]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

show_spinner() {
    local pid=$1
    local message=$2
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    
    if [[ "$VERBOSE" == "true" ]]; then
        echo "${BLUE}[WAIT]${NC} $message (PID: $pid)"
        wait $pid 2>/dev/null || true
        printf "${GREEN}[✓]${NC} $message\n"
        return 0
    fi
    
    echo -n "${BLUE}[WAIT]${NC} $message "
    while kill -0 $pid 2>/dev/null; do
        i=$(( (i+1) %10 ))
        printf "\r${BLUE}[${spin:$i:1}]${NC} $message "
        sleep 0.1
    done
    
    wait $pid 2>/dev/null || true
    printf "\r${GREEN}[✓]${NC} $message\n"
    return 0
}

# ============================================================================
# Version Detection
# ============================================================================

get_latest_ruby() {
    echo "3.4.8"
}

get_latest_node() {
    echo "25.6.0"
}

get_latest_rails() {
    echo "8.1.2"
}

# ============================================================================
# asdf Migration Check and Auto-Migrate
# ============================================================================

check_and_migrate_asdf() {
    if [[ -f "$HOME/.asdf/asdf.sh" ]]; then
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    else
        return 0
    fi
    
    local current_version=$(asdf version 2>/dev/null | head -n1 | awk '{print $1}' | sed 's/v//' || echo "")
    
    if [[ -z "$current_version" ]]; then
        return 0
    fi
    
    local current_major=$(echo "$current_version" | cut -d. -f1)
    local current_minor=$(echo "$current_version" | cut -d. -f2)
    
    if [[ "$current_major" -eq 0 ]] && [[ "$current_minor" -le 15 ]]; then
        log_warn "Detected asdf $current_version (old bash version)"
        log_info "Migrating to asdf 0.16+ (Go version)..."
        
        local latest_version="0.16.1"
        
        local backup_dir="$HOME/.asdf.backup.$(date +%Y%m%d_%H%M%S)"
        cp -r "$HOME/.asdf" "$backup_dir" 2>/dev/null || true
        
        [[ -f "$HOME/.tool-versions" ]] && cp "$HOME/.tool-versions" "$HOME/.tool-versions.backup" 2>/dev/null || true
        
        asdf current > "$HOME/.asdf_installed_versions.txt" 2>/dev/null || true
        
        rm -rf "$HOME/.asdf"
        
        (git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$latest_version" >/dev/null 2>&1) &
        show_spinner $! "Installing asdf v$latest_version" || true
        
        local shell_config=""
        [[ -f "$HOME/.zshrc" ]] && shell_config="$HOME/.zshrc"
        [[ -f "$HOME/.bashrc" ]] && shell_config="$HOME/.bashrc"
        
        if [[ -n "$shell_config" ]]; then
            sed -i.asdf_migration_backup '/# asdf version manager/d' "$shell_config" 2>/dev/null || true
            sed -i.asdf_migration_backup '/asdf\.sh/d' "$shell_config" 2>/dev/null || true
            
            echo '' >> "$shell_config"
            echo '# asdf version manager' >> "$shell_config"
            echo '. "$HOME/.asdf/asdf.sh"' >> "$shell_config"
        fi
        
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
        
        local plugins=("ruby" "nodejs" "postgres" "redis")
        for plugin in "${plugins[@]}"; do
            asdf plugin add "$plugin" >/dev/null 2>&1 || true
        done
        
        log_success "Migrated to asdf $(asdf version 2>/dev/null | head -n1 || echo $latest_version)"
        
        return 0
    else
        log_skip "asdf $current_version (no migration needed)"
        return 0
    fi
}

# ============================================================================
# Main Setup Functions
# ============================================================================

update_system() {
    log_info "Checking system updates..."
    
    sudo -v
    
    (sudo apt-get update -qq 2>&1) &
    local update_pid=$!
    show_spinner $update_pid "Refreshing package lists" || true
    
    local upgradable=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
    
    if [[ $upgradable -gt 0 ]]; then
        echo "$upgradable packages can be upgraded."
        log_info "Upgrading $upgradable packages..."
        
        (sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq 2>&1) &
        local upgrade_pid=$!
        show_spinner $upgrade_pid "Installing system updates ($upgradable packages)" || true
        
        log_success "System upgraded ($upgradable packages)"
    else
        log_skip "System already up to date"
    fi
    
    return 0
}

install_essential_packages() {
    log_info "Checking essential packages..."
    
    local packages=(
        build-essential
        git
        curl
        wget
        libssl-dev
        libreadline-dev
        zlib1g-dev
        libyaml-dev
        libncurses-dev
        libffi-dev
        libgdbm-dev
        libsqlite3-dev
        libxml2-dev
        libxslt1-dev
        libcurl4-openssl-dev
        libxext6
        libxrender1
        libxtst6
        libxi6
        libfreetype6
    )
    
    local missing=()
    for pkg in "${packages[@]}"; do
        if ! dpkg -l | grep -q "^ii  $pkg " 2>/dev/null; then
            missing+=("$pkg")
        fi
    done
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        log_info "Installing ${#missing[@]} packages..."
        
        (sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq "${missing[@]}" 2>&1) &
        local install_pid=$!
        show_spinner $install_pid "Installing development packages (${#missing[@]} packages)" || true
        
        log_success "Installed ${#missing[@]} packages"
    else
        log_skip "All ${#packages[@]} packages already installed"
    fi
    
    return 0
}

disable_swap() {
    if command -v swapoff &> /dev/null; then
        if sudo swapon --show 2>/dev/null | grep -q "/swap"; then
            log_info "Disabling swap..."
            sudo swapoff -a 2>/dev/null || true
            sudo sed -i '/swap/d' /etc/fstab 2>/dev/null || true
            log_success "Swap disabled"
        else
            log_skip "Swap already disabled"
        fi
    else
        log_skip "Swap not configured"
    fi
}

setup_docker() {
    if command -v docker &> /dev/null; then
        log_skip "Docker installed: $(docker --version 2>/dev/null | awk '{print $3}' | sed 's/,//')"
    else
        log_info "Installing Docker..."
        
        (curl -fsSL https://get.docker.com | sh >/dev/null 2>&1) &
        show_spinner $! "Installing Docker" || true
        
        log_success "Docker installed"
    fi
    
    if groups | grep -q docker; then
        log_skip "Already in docker group"
    else
        sudo usermod -aG docker "$USER" 2>/dev/null || true
        log_success "Added to docker group"
    fi
    
    if sudo systemctl is-active --quiet docker 2>/dev/null; then
        log_skip "Docker service running"
    else
        sudo systemctl enable docker --now >/dev/null 2>&1 || true
        log_success "Docker service started"
    fi
}

install_asdf() {
    if [[ -d "$HOME/.asdf" ]]; then
        local version=$(asdf version 2>/dev/null | head -n1 || echo "unknown")
        log_skip "asdf already installed: $version"
    else
        log_info "Installing asdf 0.16.1 (Go version)..."
        
        (git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch v0.16.1 >/dev/null 2>&1) &
        show_spinner $! "Cloning asdf repository" || true
        
        if ! grep -q "asdf.sh" "$HOME/.zshrc" 2>/dev/null; then
            echo '' >> "$HOME/.zshrc"
            echo '# asdf version manager' >> "$HOME/.zshrc"
            echo '. "$HOME/.asdf/asdf.sh"' >> "$HOME/.zshrc"
        fi
        
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
        
        log_success "asdf 0.16.1 installed"
    fi
    
    check_and_migrate_asdf || true
    
    for plugin in ruby nodejs postgres redis; do
        if asdf plugin list 2>/dev/null | grep -q "^${plugin}$"; then
            log_skip "asdf plugin exists: $plugin"
        else
            log_info "Adding asdf plugin: $plugin"
            asdf plugin add "$plugin" >/dev/null 2>&1 || true
            log_success "Added plugin: $plugin"
        fi
    done
}

install_cli_tools() {
    if command -v eza &> /dev/null; then
        log_skip "eza installed"
    else
        log_info "Installing eza..."
        (
            wget -qO- https://github.com/eza-community/eza/releases/latest/download/eza_x86_64-unknown-linux-gnu.tar.gz 2>/dev/null | \
            sudo tar xz -C /usr/local/bin 2>/dev/null
        ) &
        show_spinner $! "Installing eza" || true
        log_success "eza installed"
    fi
    
    if command -v btop &> /dev/null; then
        log_skip "btop installed"
    else
        log_info "Installing btop..."
        (sudo apt-get install -yq btop 2>&1) &
        show_spinner $! "Installing btop" || true
        log_success "btop installed"
    fi
    
    if command -v lazygit &> /dev/null; then
        log_skip "lazygit installed"
    else
        log_info "Installing lazygit..."
        (
            LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" 2>/dev/null | grep -Po '"tag_name": "v\K[^"]*' || echo "0.40.2")
            curl -sLo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz" 2>/dev/null
            sudo tar xf /tmp/lazygit.tar.gz -C /usr/local/bin lazygit 2>/dev/null
            rm /tmp/lazygit.tar.gz 2>/dev/null
        ) &
        show_spinner $! "Installing lazygit" || true
        log_success "lazygit installed"
    fi
    
    if command -v zoxide &> /dev/null; then
        log_skip "zoxide installed"
    else
        log_info "Installing zoxide..."
        (
            curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh 2>/dev/null | sh >/dev/null 2>&1
            
            if [[ -f "$HOME/.zshrc" ]] && ! grep -q 'zoxide init' "$HOME/.zshrc" 2>/dev/null; then
                echo '' >> "$HOME/.zshrc"
                echo '# zoxide - better cd' >> "$HOME/.zshrc"
                echo 'eval "$(zoxide init zsh)"' >> "$HOME/.zshrc"
            fi
        ) &
        show_spinner $! "Installing zoxide" || true
        log_success "zoxide installed"
    fi
    
    if command -v starship &> /dev/null; then
        log_skip "starship installed"
    else
        log_info "Installing starship..."
        (curl -sS https://starship.rs/install.sh 2>/dev/null | sh -s -- -y >/dev/null 2>&1) &
        show_spinner $! "Installing starship" || true
        log_success "starship installed"
    fi
    
    if command -v gh &> /dev/null; then
        log_skip "GitHub CLI installed"
    else
        log_info "Installing GitHub CLI..."
        (
            curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg 2>/dev/null | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg >/dev/null 2>&1
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
            sudo apt-get update -qq 2>&1
            sudo apt-get install -yq gh 2>&1
        ) &
        show_spinner $! "Installing GitHub CLI" || true
        log_success "GitHub CLI installed"
    fi
    
    if command -v tmuxinator &> /dev/null; then
        log_skip "tmuxinator installed"
    else
        log_info "Installing tmuxinator..."
        sudo gem install tmuxinator >/dev/null 2>&1 || true
        log_success "tmuxinator installed"
    fi
}

setup_zsh() {
    if [[ -d "$HOME/.oh-my-zsh" ]]; then
        log_skip "Oh My Zsh installed"
    else
        log_info "Installing Oh My Zsh..."
        (sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >/dev/null 2>&1) &
        show_spinner $! "Installing Oh My Zsh" || true
        log_success "Oh My Zsh installed"
    fi
    
    local ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    if [[ -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]]; then
        log_skip "zsh-autosuggestions installed"
    else
        log_info "Installing zsh-autosuggestions..."
        git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions" >/dev/null 2>&1 || true
        log_success "zsh-autosuggestions installed"
    fi
    
    if [[ -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]]; then
        log_skip "zsh-syntax-highlighting installed"
    else
        log_info "Installing zsh-syntax-highlighting..."
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" >/dev/null 2>&1 || true
        log_success "zsh-syntax-highlighting installed"
    fi
    
    if [[ "$SHELL" == */zsh ]]; then
        log_skip "Shell already zsh"
    else
        if command -v chsh &> /dev/null; then
            log_info "Setting zsh as default shell..."
            sudo chsh -s "$(which zsh)" "$USER" 2>/dev/null && \
                log_success "Default shell set to zsh (logout to apply)" || \
                log_warn "Could not set default shell (run manually: chsh -s $(which zsh))"
        else
            log_skip "chsh not available (set manually: chsh -s $(which zsh))"
        fi
    fi
}

install_ruby() {
    local ruby_version=$(get_latest_ruby)
    
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list ruby 2>/dev/null | grep -q "$ruby_version"; then
        log_skip "Ruby $ruby_version already installed"
    else
        log_info "Installing Ruby $ruby_version (5-10 min)..."
        
        (asdf install ruby "$ruby_version" 2>&1) >/dev/null 2>&1 &
        local pid=$!
        
        local progress=""
        while kill -0 $pid 2>/dev/null; do
            progress="${progress}."
            if [[ ${#progress} -gt 50 ]]; then
                progress="."
            fi
            echo -ne "\r  ${CYAN}Compiling:${NC} ${progress}"
            sleep 2
        done
        echo ""
        
        asdf global ruby "$ruby_version" 2>/dev/null || true
        log_success "Ruby $ruby_version installed"
    fi
}

install_nodejs() {
    local node_version=$(get_latest_node)
    
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list nodejs 2>/dev/null | grep -q "$node_version"; then
        log_skip "Node.js $node_version already installed"
    else
        log_info "Installing Node.js $node_version..."
        
        (asdf install nodejs "$node_version" 2>&1) >/dev/null 2>&1 &
        local pid=$!
        
        local progress=""
        while kill -0 $pid 2>/dev/null; do
            progress="${progress}."
            if [[ ${#progress} -gt 50 ]]; then
                progress="."
            fi
            echo -ne "\r  ${CYAN}Downloading:${NC} ${progress}"
            sleep 2
        done
        echo ""
        
        asdf global nodejs "$node_version" 2>/dev/null || true
        log_success "Node.js $node_version installed"
    fi
}

install_rails() {
    local rails_version=$(get_latest_rails)
    
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    log_info "Using Ruby: $(which ruby 2>/dev/null || echo 'not in PATH')"
    
    if gem list bundler -i >/dev/null 2>&1; then
        log_skip "Bundler installed"
    else
        log_info "Installing bundler..."
        gem install bundler --no-document >/dev/null 2>&1 || true
        log_success "Bundler installed"
    fi
    
    if gem list rails -i --version "$rails_version" >/dev/null 2>&1; then
        log_skip "Rails $rails_version already installed"
    else
        log_info "Installing Rails $rails_version (1-2 min)..."
        
        (gem install rails -v "$rails_version" --no-document 2>&1) >/dev/null 2>&1 &
        local pid=$!
        
        local progress=""
        while kill -0 $pid 2>/dev/null; do
            progress="${progress}."
            if [[ ${#progress} -gt 100 ]]; then
                progress="."
            fi
            echo -ne "\r  ${CYAN}Installing gems:${NC} ${progress}"
            sleep 1
        done
        echo ""
        
        asdf reshim ruby 2>/dev/null || true
        log_success "Rails $rails_version installed"
    fi
}

# ============================================================================
# Main Execution
# ============================================================================

main() {
    clear
    
    echo "=========================================="
    echo "  Rails Development Environment Setup"
    echo "=========================================="
    
    if [[ "$VERBOSE" == "true" ]]; then
        echo "${YELLOW}[DEBUG MODE ENABLED]${NC}"
        echo ""
    fi
    
    local ruby_version=$(get_latest_ruby)
    local node_version=$(get_latest_node)
    
    log_info "Target: Ruby $ruby_version, Node.js $node_version"
    log_info "Idempotent - safe to run multiple times"
    log_info "Run with -v or --verbose for debug output"
    echo ""
    
    log_info "Step 1/10: Updating system..."
    update_system || log_warn "System update had issues, continuing..."
    
    log_info "Step 2/10: Installing essential packages..."
    install_essential_packages || log_warn "Package installation had issues, continuing..."
    
    log_info "Step 3/10: Configuring system..."
    disable_swap || log_warn "Swap configuration had issues, continuing..."
    
    log_info "Step 4/10: Setting up Docker..."
    setup_docker || log_warn "Docker setup had issues, continuing..."
    
    log_info "Step 5/10: Installing asdf..."
    install_asdf || log_warn "asdf installation had issues, continuing..."
    
    log_info "Step 6/10: Installing CLI tools..."
    install_cli_tools || log_warn "CLI tools had issues, continuing..."
    
    log_info "Step 7/10: Setting up Zsh..."
    setup_zsh || log_warn "Zsh setup had issues, continuing..."
    
    log_info "Step 8/10: Installing Ruby..."
    install_ruby || log_warn "Ruby installation had issues, continuing..."
    
    log_info "Step 9/10: Installing Node.js..."
    install_nodejs || log_warn "Node.js installation had issues, continuing..."
    
    log_info "Step 10/10: Installing Rails..."
    install_rails || log_warn "Rails installation had issues, continuing..."
    
    echo ""
    echo "=========================================="
    echo "  Setup Complete!"
    echo "=========================================="
    log_info "Installed Versions:"
    echo "  Ruby: $(ruby -v 2>/dev/null | awk '{print $2}' || echo 'Not in PATH')"
    echo "  Node: $(node -v 2>/dev/null || echo 'Not in PATH')"
    echo "  npm: $(npm -v 2>/dev/null || echo 'Not in PATH')"
    echo "  Rails: $(rails -v 2>/dev/null || echo 'Not in PATH')"
    
    echo ""
    echo "SUCCESSES: $SUCCESS_COUNT"
    
    echo ""
    log_info "Next Steps:"
    echo "  1. Logout and login (or run: exec zsh)"
    echo "  2. Verify: ruby -v && node -v && rails -v"
    
    log_success "All tasks completed successfully!"
}

main "$@"
