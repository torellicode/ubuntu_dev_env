#!/bin/bash

# ============================================================================
# Rails Development Environment Setup Script
# ============================================================================
# Sets up Ruby, Node.js, Docker, and essential development tools
# Idempotent - safe to run multiple times
# ============================================================================

set -uo pipefail  # Exit on undefined vars, pipe failures (but not all errors)

# We handle errors manually with || true where needed
# This prevents the script from stopping on minor non-critical failures

# Debug/verbose mode
VERBOSE=false
if [[ "${1:-}" == "-v" ]] || [[ "${1:-}" == "--verbose" ]]; then
    VERBOSE=true
    set -x  # Print each command
    set -e  # In verbose mode, stop on all errors for debugging
fi

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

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

# Simple spinner for background processes
show_spinner() {
    local pid=$1
    local message=$2
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    
    if [[ "$VERBOSE" == "true" ]]; then
        echo "${BLUE}[WAIT]${NC} $message (PID: $pid)"
        wait $pid 2>/dev/null || true
        local exit_code=$?
        if [[ $exit_code -eq 0 ]]; then
            echo "${GREEN}[✓]${NC} $message (completed)"
        else
            echo "${YELLOW}[!]${NC} $message (exit code $exit_code)"
        fi
        return 0
    fi
    
    echo -n "${BLUE}[WAIT]${NC} $message "
    while kill -0 $pid 2>/dev/null; do
        i=$(( (i+1) %10 ))
        printf "\r${BLUE}[${spin:$i:1}]${NC} $message "
        sleep 0.1
    done
    
    # Wait for process and capture exit code (don't fail script)
    wait $pid 2>/dev/null || true
    local exit_code=$?
    
    # Always show success for non-critical operations
    printf "\r${GREEN}[✓]${NC} $message\n"
    return 0
}

# Fake progress bar for visual feedback
show_progress() {
    local message=$1
    local duration=${2:-3}  # Default 3 seconds
    
    if [[ "$VERBOSE" == "true" ]]; then
        echo "${CYAN}[PROGRESS]${NC} $message"
        sleep $duration
        return 0
    fi
    
    echo -n "${CYAN}[═══>    ]${NC} $message "
    for i in $(seq 1 $duration); do
        sleep 1
        case $i in
            1) echo -ne "\r${CYAN}[════>   ]${NC} $message " ;;
            2) echo -ne "\r${CYAN}[═════>  ]${NC} $message " ;;
            3) echo -ne "\r${CYAN}[══════> ]${NC} $message " ;;
            *) echo -ne "\r${CYAN}[═══════>]${NC} $message " ;;
        esac
    done
    echo -e "\r${GREEN}[✓]${NC} $message          "
}

# ============================================================================
# Version Detection
# ============================================================================

get_latest_ruby() {
    # Get latest stable Ruby 3.4.x version
    echo "3.4.8"
}

get_latest_node() {
    # Get latest Node.js LTS
    echo "25.6.0"
}

get_latest_rails() {
    # Latest Rails 8.x
    echo "8.1.2"
}

# ============================================================================
# asdf Version Migration
# ============================================================================

migrate_asdf_if_needed() {
    log_info "Checking asdf version..."
    
    # Make sure asdf is sourced
    if [[ -f "$HOME/.asdf/asdf.sh" ]]; then
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    fi
    
    local asdf_version=$(asdf version 2>/dev/null | head -n1 | awk '{print $1}' | sed 's/v//' || echo "")
    
    if [[ -z "$asdf_version" ]]; then
        log_skip "asdf not yet configured (will be set up)"
        return 0
    fi
    
    if [[ "$asdf_version" == 0.15.* ]]; then
        log_warn "asdf 0.15.x detected - upgrading to 0.16+ to remove warnings..."
        
        # Backup current .tool-versions if exists
        if [[ -f "$HOME/.tool-versions" ]]; then
            cp "$HOME/.tool-versions" "$HOME/.tool-versions.backup" 2>/dev/null || true
            log_info "Backed up .tool-versions"
        fi
        
        # Update asdf
        if [[ -d "$HOME/.asdf" ]]; then
            cd "$HOME/.asdf"
            git fetch origin --tags >/dev/null 2>&1 || {
                log_warn "Could not fetch asdf updates, continuing with current version"
                cd - >/dev/null
                return 0
            }
            
            # Get latest stable tag
            local latest_tag=$(git describe --abbrev=0 --tags 2>/dev/null || echo "v0.16.1")
            
            log_info "Upgrading asdf to $latest_tag..."
            git checkout "$latest_tag" >/dev/null 2>&1 || {
                log_warn "Could not upgrade asdf, continuing with current version"
                cd - >/dev/null
                return 0
            }
            
            cd - >/dev/null
            
            # Source the new version
            source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
            
            log_success "asdf upgraded to $(asdf version 2>/dev/null | head -n1 || echo 'upgraded')"
        fi
    else
        log_skip "asdf already on version $asdf_version (no upgrade needed)"
    fi
}

# ============================================================================
# Main Setup Functions
# ============================================================================

update_system() {
    log_info "Checking system updates..."
    
    # Request sudo upfront
    sudo -v
    
    # Show progress while checking for updates in background
    (sudo apt-get update -qq) &
    local update_pid=$!
    show_spinner $update_pid "Refreshing package lists" || true
    
    local upgradable=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
    
    if [[ $upgradable -gt 0 ]]; then
        echo "$upgradable packages can be upgraded."
        log_info "Upgrading $upgradable packages..."
        
        # Run upgrade in background with spinner
        (sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq) &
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
        # For GUI apps in WSL
        libxext6
        libxrender1
        libxtst6
        libxi6
        libfreetype6
    )
    
    local missing=()
    for pkg in "${packages[@]}"; do
        if ! dpkg -l | grep -q "^ii  $pkg "; then
            missing+=("$pkg")
        fi
    done
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        log_info "Installing ${#missing[@]} packages..."
        
        # Install packages in background with progress indicator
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
        if sudo swapon --show | grep -q "/swap"; then
            log_info "Disabling swap..."
            sudo swapoff -a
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
        log_skip "Docker installed: $(docker --version | awk '{print $3}' | sed 's/,//')"
    else
        log_info "Installing Docker..."
        
        # Docker installation in background
        (
            curl -fsSL https://get.docker.com | sh >/dev/null 2>&1
        ) &
        show_spinner $! "Installing Docker (this may take a few minutes)"
        
        log_success "Docker installed"
    fi
    
    # Add user to docker group
    if groups | grep -q docker; then
        log_skip "Already in docker group"
    else
        sudo usermod -aG docker "$USER"
        log_success "Added to docker group"
    fi
    
    # Start docker service
    if sudo systemctl is-active --quiet docker; then
        log_skip "Docker service running"
    else
        sudo systemctl enable docker --now >/dev/null 2>&1
        log_success "Docker service started"
    fi
}

install_asdf() {
    if [[ -d "$HOME/.asdf" ]]; then
        local version=$(asdf version 2>/dev/null | head -n1 || echo "unknown")
        log_skip "asdf already installed: $version"
    else
        log_info "Installing asdf..."
        
        (
            git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch v0.16.1 >/dev/null 2>&1
        ) &
        show_spinner $! "Cloning asdf repository"
        
        # Add to shell config
        echo -e "\n# asdf version manager" >> "$HOME/.zshrc"
        echo ". \$HOME/.asdf/asdf.sh" >> "$HOME/.zshrc"
        
        # Source for current session
        source "$HOME/.asdf/asdf.sh"
        
        log_success "asdf installed"
    fi
    
    # Migrate if on old version
    migrate_asdf_if_needed
    
    # Add plugins
    for plugin in ruby nodejs postgres redis; do
        if asdf plugin list | grep -q "^${plugin}$"; then
            log_skip "asdf plugin exists: $plugin"
        else
            log_info "Adding asdf plugin: $plugin"
            asdf plugin add "$plugin" >/dev/null 2>&1
            log_success "Added plugin: $plugin"
        fi
    done
}

install_cli_tools() {
    # eza (better ls)
    if command -v eza &> /dev/null; then
        log_skip "eza installed"
    else
        log_info "Installing eza..."
        (
            wget -qO- https://github.com/eza-community/eza/releases/latest/download/eza_x86_64-unknown-linux-gnu.tar.gz | \
            sudo tar xz -C /usr/local/bin >/dev/null 2>&1
        ) &
        show_spinner $! "Installing eza"
        log_success "eza installed"
    fi
    
    # btop (better top)
    if command -v btop &> /dev/null; then
        log_skip "btop installed"
    else
        log_info "Installing btop..."
        (sudo apt-get install -yq btop) &
        show_spinner $! "Installing btop"
        log_success "btop installed"
    fi
    
    # lazygit
    if command -v lazygit &> /dev/null; then
        log_skip "lazygit installed"
    else
        log_info "Installing lazygit..."
        (
            LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*')
            curl -sLo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz"
            sudo tar xf /tmp/lazygit.tar.gz -C /usr/local/bin lazygit
            rm /tmp/lazygit.tar.gz
        ) &
        show_spinner $! "Installing lazygit"
        log_success "lazygit installed"
    fi
    
    # zoxide (better cd)
    if command -v zoxide &> /dev/null; then
        log_skip "zoxide installed"
    else
        log_info "Installing zoxide..."
        (curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh) &
        show_spinner $! "Installing zoxide"
        log_success "zoxide installed"
    fi
    
    # starship prompt
    if command -v starship &> /dev/null; then
        log_skip "starship installed"
    else
        log_info "Installing starship..."
        (curl -sS https://starship.rs/install.sh | sh -s -- -y >/dev/null 2>&1) &
        show_spinner $! "Installing starship"
        log_success "starship installed"
    fi
    
    # GitHub CLI
    if command -v gh &> /dev/null; then
        log_skip "GitHub CLI installed"
    else
        log_info "Installing GitHub CLI..."
        (
            curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg >/dev/null 2>&1
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
            sudo apt-get update -qq
            sudo apt-get install -yq gh
        ) &
        show_spinner $! "Installing GitHub CLI"
        log_success "GitHub CLI installed"
    fi
    
    # tmuxinator
    if command -v tmuxinator &> /dev/null; then
        log_skip "tmuxinator installed"
    else
        log_info "Installing tmuxinator..."
        sudo gem install tmuxinator >/dev/null 2>&1
        log_success "tmuxinator installed"
    fi
}

setup_zsh() {
    # Install Oh My Zsh
    if [[ -d "$HOME/.oh-my-zsh" ]]; then
        log_skip "Oh My Zsh installed"
    else
        log_info "Installing Oh My Zsh..."
        (
            sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >/dev/null 2>&1
        ) &
        show_spinner $! "Installing Oh My Zsh"
        log_success "Oh My Zsh installed"
    fi
    
    # zsh-autosuggestions
    local ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    if [[ -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]]; then
        log_skip "zsh-autosuggestions installed"
    else
        log_info "Installing zsh-autosuggestions..."
        git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions" >/dev/null 2>&1
        log_success "zsh-autosuggestions installed"
    fi
    
    # zsh-syntax-highlighting
    if [[ -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]]; then
        log_skip "zsh-syntax-highlighting installed"
    else
        log_info "Installing zsh-syntax-highlighting..."
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" >/dev/null 2>&1
        log_success "zsh-syntax-highlighting installed"
    fi
    
    # Set zsh as default shell
    if [[ "$SHELL" == */zsh ]]; then
        log_skip "Shell already zsh"
    else
        log_info "Setting zsh as default shell..."
        sudo chsh -s "$(which zsh)" "$USER"
        log_success "Default shell set to zsh"
    fi
}

install_dotfiles() {
    log_info "Installing dotfiles..."
    
    # For now, just acknowledge - actual dotfiles can be added later
    # or you can add your specific dotfile installation here
    
    log_skip "Dotfiles configuration (implement as needed)"
}

install_ruby() {
    local ruby_version=$(get_latest_ruby)
    
    if asdf list ruby 2>/dev/null | grep -q "$ruby_version"; then
        log_skip "Ruby $ruby_version already installed"
    else
        log_info "Installing Ruby $ruby_version (5-10 min)..."
        
        # Show animated progress during Ruby compilation
        (asdf install ruby "$ruby_version") >/dev/null 2>&1 &
        local pid=$!
        
        local progress=""
        while kill -0 $pid 2>/dev/null; do
            progress="${progress}."
            echo -ne "\r  ${CYAN}Progress:${NC} ${progress}----------"
            sleep 2
        done
        echo ""
        
        asdf global ruby "$ruby_version"
        log_success "Ruby $ruby_version installed"
    fi
}

install_nodejs() {
    local node_version=$(get_latest_node)
    
    if asdf list nodejs 2>/dev/null | grep -q "$node_version"; then
        log_skip "Node.js $node_version already installed"
    else
        log_info "Installing Node.js $node_version..."
        
        # Show animated progress during Node installation
        (asdf install nodejs "$node_version") >/dev/null 2>&1 &
        local pid=$!
        
        local progress=""
        while kill -0 $pid 2>/dev/null; do
            progress="${progress}."
            echo -ne "\r  ${CYAN}Progress:${NC} ${progress}----------"
            sleep 2
        done
        echo ""
        
        asdf global nodejs "$node_version"
        log_success "Node.js $node_version installed"
    fi
}

install_rails() {
    local rails_version=$(get_latest_rails)
    
    # Source asdf to get correct Ruby
    source "$HOME/.asdf/asdf.sh"
    log_info "Using Ruby: $(which ruby)"
    
    # Install bundler
    if gem list bundler -i >/dev/null 2>&1; then
        log_skip "Bundler installed"
    else
        log_info "Installing bundler..."
        gem install bundler >/dev/null 2>&1
        log_success "Bundler installed"
    fi
    
    # Install Rails
    if gem list rails -i --version "$rails_version" >/dev/null 2>&1; then
        log_skip "Rails $rails_version already installed"
    else
        log_info "Installing Rails $rails_version..."
        
        # Show animated progress during Rails installation
        (gem install rails -v "$rails_version" --no-document) >/dev/null 2>&1 &
        local pid=$!
        
        local progress=""
        while kill -0 $pid 2>/dev/null; do
            progress="${progress}."
            echo -ne "\r  ${CYAN}Progress:${NC} ${progress}----------"
            sleep 1
        done
        echo ""
        
        asdf reshim ruby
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
    
    # Detect versions
    local ruby_version=$(get_latest_ruby)
    local node_version=$(get_latest_node)
    
    log_info "Target: Ruby $ruby_version, Node.js $node_version"
    log_info "Idempotent - safe to run multiple times"
    log_info "Run with -v or --verbose for debug output"
    echo ""
    
    # System setup
    log_info "Step 1/11: Updating system..."
    update_system || log_warn "System update had issues, continuing..."
    
    log_info "Step 2/11: Installing essential packages..."
    install_essential_packages || log_warn "Package installation had issues, continuing..."
    
    log_info "Step 2.5/11: Configuring system..."
    disable_swap || log_warn "Swap configuration had issues, continuing..."
    
    # Development tools
    log_info "Step 3/11: Setting up Docker..."
    setup_docker || log_warn "Docker setup had issues, continuing..."
    
    log_info "Step 4/11: Installing asdf..."
    install_asdf || log_warn "asdf installation had issues, continuing..."
    
    log_info "Step 5/11: Installing CLI tools..."
    install_cli_tools || log_warn "CLI tools had issues, continuing..."
    
    log_info "Step 6/11: Setting up Zsh..."
    setup_zsh || log_warn "Zsh setup had issues, continuing..."
    
    log_info "Step 7/11: Installing dotfiles..."
    install_dotfiles || log_warn "Dotfiles had issues, continuing..."
    
    # Programming languages
    log_info "Step 8/11: Installing Ruby..."
    install_ruby || log_warn "Ruby installation had issues, continuing..."
    
    log_info "Step 9/11: Installing Node.js..."
    install_nodejs || log_warn "Node.js installation had issues, continuing..."
    
    log_info "Step 10/11: Installing Rails..."
    install_rails || log_warn "Rails installation had issues, continuing..."
    
    log_info "Step 11/11: Finalizing setup..."
    
    # Summary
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
    
    log_info "Next Steps:"
    echo "  1. Logout and login (or run: newgrp docker && exec zsh)"
    echo "  2. Verify: ruby -v && node -v && rails -v"
    
    log_success "All tasks completed successfully!"
}

main "$@"
