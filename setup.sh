#!/bin/bash

# ============================================================================
# Rails Development Environment Setup Script
# ============================================================================
# For remote development - IDE/editor agnostic
# Dynamically fetches and installs the LATEST versions of all tools
# Updated: 2025-02-04
# ============================================================================

set -uo pipefail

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

# ============================================================================
# Helper Functions
# ============================================================================

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; ((SUCCESS_COUNT++)); }
log_skip() { echo -e "${YELLOW}[SKIP]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

show_spinner() {
    local pid=$1
    local message=$2
    local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local i=0
    
    if [[ "$VERBOSE" == "true" ]]; then
        echo "${BLUE}[WAIT]${NC} $message"
        wait $pid 2>/dev/null || true
        echo "${GREEN}[✓]${NC} $message"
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
}

get_latest_github_release() {
    local repo=$1
    local fallback=$2
    local version=$(curl -s "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null | grep '"tag_name"' | sed -E 's/.*"v?([^"]+)".*/\1/' | head -1)
    echo "${version:-$fallback}"
}

# ============================================================================
# Dynamic Version Detection
# ============================================================================

get_latest_ruby() {
    local version=$(curl -s https://www.ruby-lang.org/en/downloads/ 2>/dev/null | grep -oP 'Ruby \K[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    echo "${version:-3.4.8}"
}

get_latest_node() {
    local version=$(curl -s https://nodejs.org/dist/index.json 2>/dev/null | grep -oP '"version":"v\K[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    echo "${version:-22.12.0}"
}

get_latest_rails() {
    local version=$(curl -s https://rubygems.org/api/v1/gems/rails.json 2>/dev/null | grep -oP '"version":"\K[^"]+' | head -1)
    echo "${version:-8.1.2}"
}

get_latest_asdf() {
    get_latest_github_release "asdf-vm/asdf" "0.18.0"
}

# ============================================================================
# asdf Auto-Migration
# ============================================================================

check_and_migrate_asdf() {
    if [[ -f "$HOME/.asdf/asdf.sh" ]]; then
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    else
        return 0
    fi
    
    local current=$(asdf version 2>/dev/null | head -n1 | awk '{print $1}' | sed 's/v//' || echo "")
    if [[ -z "$current" ]]; then
        return 0
    fi
    
    local latest=$(get_latest_asdf)
    local cur_major=$(echo "$current" | cut -d. -f1)
    local cur_minor=$(echo "$current" | cut -d. -f2)
    
    if [[ "$cur_major" -eq 0 ]] && [[ "$cur_minor" -le 15 ]]; then
        log_warn "asdf $current detected (old bash version)"
        log_info "Migrating to asdf $latest (Go version)..."
        
        cp -r "$HOME/.asdf" "$HOME/.asdf.backup.$(date +%s)" 2>/dev/null || true
        if [[ -f "$HOME/.tool-versions" ]]; then
            cp "$HOME/.tool-versions" "$HOME/.tool-versions.backup" 2>/dev/null || true
        fi
        asdf current > "$HOME/.asdf_versions.txt" 2>/dev/null || true
        
        rm -rf "$HOME/.asdf"
        
        git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$latest" >/dev/null 2>&1 &
        show_spinner $! "Installing asdf v$latest"
        
        local cfg="${HOME}/.zshrc"
        if [[ ! -f "$cfg" ]]; then
            cfg="${HOME}/.bashrc"
        fi
        
        if [[ -f "$cfg" ]]; then
            sed -i.bak '/# asdf/d; /asdf\.sh/d' "$cfg" 2>/dev/null || true
            echo '' >> "$cfg"
            echo '# asdf version manager' >> "$cfg"
            echo '. "$HOME/.asdf/asdf.sh"' >> "$cfg"
        fi
        
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
        for p in ruby nodejs postgres redis; do
            asdf plugin add "$p" >/dev/null 2>&1 || true
        done
        
        log_success "Migrated to asdf $latest"
    elif [[ "$current" != "$latest" ]]; then
        log_info "asdf $current (latest: $latest - upgrade available)"
    else
        log_skip "asdf $current (latest)"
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
        log_info "Upgrading $up packages..."
        sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq 2>&1 &
        show_spinner $! "Installing updates ($up packages)"
        log_success "System upgraded"
    else
        log_skip "System up to date"
    fi
}

install_essential_packages() {
    local pkgs=(build-essential git curl wget libssl-dev libreadline-dev zlib1g-dev libyaml-dev libncurses-dev libffi-dev libgdbm-dev libsqlite3-dev libxml2-dev libxslt1-dev libcurl4-openssl-dev libxext6 libxrender1 libxtst6 libxi6 libfreetype6)
    
    local missing=()
    for p in "${pkgs[@]}"; do
        if ! dpkg -l | grep -q "^ii  $p " 2>/dev/null; then
            missing+=("$p")
        fi
    done
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        log_info "Installing ${#missing[@]} packages..."
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq "${missing[@]}" 2>&1 &
        show_spinner $! "Installing dev packages (${#missing[@]})"
        log_success "Packages installed"
    else
        log_skip "All packages installed"
    fi
}

disable_swap() {
    if command -v swapoff &>/dev/null && sudo swapon --show 2>/dev/null | grep -q "/swap"; then
        sudo swapoff -a 2>/dev/null || true
        sudo sed -i '/swap/d' /etc/fstab 2>/dev/null || true
        log_success "Swap disabled"
    else
        log_skip "Swap not active"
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
    
    if groups | grep -q docker; then
        log_skip "In docker group"
    else
        sudo usermod -aG docker "$USER" 2>/dev/null
        log_success "Added to docker group"
    fi
    
    if sudo systemctl is-active --quiet docker 2>/dev/null; then
        log_skip "Docker running"
    else
        sudo systemctl enable docker --now >/dev/null 2>&1
        log_success "Docker started"
    fi
}

install_asdf() {
    local ver=$(get_latest_asdf)
    
    if [[ -d "$HOME/.asdf" ]]; then
        log_skip "asdf installed: $(asdf version 2>/dev/null | head -n1 || echo 'unknown')"
    else
        log_info "Installing asdf $ver..."
        git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$ver" >/dev/null 2>&1 &
        show_spinner $! "Cloning asdf"
        
        if ! grep -q "asdf.sh" "$HOME/.zshrc" 2>/dev/null; then
            echo '' >> "$HOME/.zshrc"
            echo '# asdf version manager' >> "$HOME/.zshrc"
            echo '. "$HOME/.asdf/asdf.sh"' >> "$HOME/.zshrc"
        fi
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
        log_success "asdf $ver installed"
    fi
    
    check_and_migrate_asdf
    
    for p in ruby nodejs postgres redis; do
        if asdf plugin list 2>/dev/null | grep -q "^$p$"; then
            log_skip "Plugin: $p"
        else
            asdf plugin add "$p" >/dev/null 2>&1
            log_success "Added plugin: $p"
        fi
    done
}

install_cli_tools() {
    # eza
    if command -v eza &>/dev/null; then
        log_skip "eza installed"
    else
        log_info "Installing eza..."
        wget -qO- "https://github.com/eza-community/eza/releases/latest/download/eza_x86_64-unknown-linux-gnu.tar.gz" 2>/dev/null | sudo tar xz -C /usr/local/bin 2>/dev/null &
        show_spinner $! "Installing eza"
        log_success "eza installed"
    fi
    
    # btop
    if command -v btop &>/dev/null; then
        log_skip "btop installed"
    else
        log_info "Installing btop..."
        sudo apt-get install -yq btop 2>&1 &
        show_spinner $! "Installing btop"
        log_success "btop installed"
    fi
    
    # lazygit
    if command -v lazygit &>/dev/null; then
        log_skip "lazygit installed"
    else
        log_info "Installing lazygit..."
        local lz_ver=$(get_latest_github_release "jesseduffield/lazygit" "0.44.1")
        curl -sLo /tmp/lg.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${lz_ver}/lazygit_${lz_ver}_Linux_x86_64.tar.gz" 2>/dev/null
        sudo tar xf /tmp/lg.tar.gz -C /usr/local/bin lazygit 2>/dev/null
        rm /tmp/lg.tar.gz 2>/dev/null &
        show_spinner $! "Installing lazygit"
        log_success "lazygit installed"
    fi
    
    # zoxide
    if command -v zoxide &>/dev/null; then
        log_skip "zoxide installed"
    else
        log_info "Installing zoxide..."
        curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh 2>/dev/null | sh >/dev/null 2>&1 &
        show_spinner $! "Installing zoxide"
        
        if [[ -f "$HOME/.zshrc" ]] && ! grep -q 'zoxide init' "$HOME/.zshrc" 2>/dev/null; then
            echo '' >> "$HOME/.zshrc"
            echo '# zoxide - better cd' >> "$HOME/.zshrc"
            echo 'eval "$(zoxide init zsh)"' >> "$HOME/.zshrc"
        fi
        log_success "zoxide installed"
    fi
    
    # starship
    if command -v starship &>/dev/null; then
        log_skip "starship installed"
    else
        log_info "Installing starship..."
        curl -sS https://starship.rs/install.sh 2>/dev/null | sh -s -- -y >/dev/null 2>&1 &
        show_spinner $! "Installing starship"
        log_success "starship installed"
    fi
    
    # GitHub CLI
    if command -v gh &>/dev/null; then
        log_skip "GitHub CLI installed"
    else
        log_info "Installing GitHub CLI..."
        curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg 2>/dev/null | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg >/dev/null 2>&1
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
        sudo apt-get update -qq 2>&1 &
        local gh_pid=$!
        show_spinner $gh_pid "Updating package list"
        sudo apt-get install -yq gh 2>&1 &
        show_spinner $! "Installing GitHub CLI"
        log_success "GitHub CLI installed"
    fi
    
    # tmuxinator
    if command -v tmuxinator &>/dev/null; then
        log_skip "tmuxinator installed"
    else
        log_info "Installing tmuxinator..."
        sudo gem install tmuxinator >/dev/null 2>&1
        log_success "tmuxinator installed"
    fi
}

setup_zsh() {
    if [[ -d "$HOME/.oh-my-zsh" ]]; then
        log_skip "Oh My Zsh installed"
    else
        log_info "Installing Oh My Zsh..."
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >/dev/null 2>&1 &
        show_spinner $! "Installing Oh My Zsh"
        log_success "Oh My Zsh installed"
    fi
    
    local zc="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    
    if [[ -d "$zc/plugins/zsh-autosuggestions" ]]; then
        log_skip "zsh-autosuggestions"
    else
        log_info "Installing zsh-autosuggestions..."
        git clone https://github.com/zsh-users/zsh-autosuggestions "$zc/plugins/zsh-autosuggestions" >/dev/null 2>&1
        log_success "zsh-autosuggestions"
    fi
    
    if [[ -d "$zc/plugins/zsh-syntax-highlighting" ]]; then
        log_skip "zsh-syntax-highlighting"
    else
        log_info "Installing zsh-syntax-highlighting..."
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$zc/plugins/zsh-syntax-highlighting" >/dev/null 2>&1
        log_success "zsh-syntax-highlighting"
    fi
    
    if [[ "$SHELL" == */zsh ]]; then
        log_skip "Shell is zsh"
    else
        if command -v chsh &>/dev/null; then
            log_info "Setting zsh as default shell..."
            if sudo chsh -s "$(which zsh)" "$USER" 2>/dev/null; then
                log_success "Set zsh (logout required)"
            else
                log_warn "chsh failed - run manually: chsh -s $(which zsh)"
            fi
        else
            log_skip "chsh unavailable"
        fi
    fi
}

install_ruby() {
    local ver=$(get_latest_ruby)
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list ruby 2>/dev/null | grep -q "$ver"; then
        log_skip "Ruby $ver installed"
    else
        log_info "Installing Ruby $ver (5-10 min)..."
        asdf install ruby "$ver" 2>&1 >/dev/null 2>&1 &
        local pid=$!
        local p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."
            if [[ ${#p} -gt 50 ]]; then
                p="."
            fi
            echo -ne "\r  ${CYAN}Compiling:${NC} $p"
            sleep 2
        done
        echo ""
        asdf global ruby "$ver" 2>/dev/null
        log_success "Ruby $ver installed"
    fi
}

install_nodejs() {
    local ver=$(get_latest_node)
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list nodejs 2>/dev/null | grep -q "$ver"; then
        log_skip "Node.js $ver installed"
    else
        log_info "Installing Node.js $ver..."
        asdf install nodejs "$ver" 2>&1 >/dev/null 2>&1 &
        local pid=$!
        local p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."
            if [[ ${#p} -gt 50 ]]; then
                p="."
            fi
            echo -ne "\r  ${CYAN}Downloading:${NC} $p"
            sleep 2
        done
        echo ""
        asdf global nodejs "$ver" 2>/dev/null
        log_success "Node.js $ver installed"
    fi
}

install_rails() {
    local ver=$(get_latest_rails)
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if gem list bundler -i >/dev/null 2>&1; then
        log_skip "Bundler installed"
    else
        log_info "Installing bundler..."
        gem install bundler --no-document >/dev/null 2>&1
        log_success "Bundler installed"
    fi
    
    if gem list rails -i --version "$ver" >/dev/null 2>&1; then
        log_skip "Rails $ver installed"
    else
        log_info "Installing Rails $ver (1-2 min)..."
        gem install rails -v "$ver" --no-document 2>&1 >/dev/null 2>&1 &
        local pid=$!
        local p=""
        while kill -0 $pid 2>/dev/null; do
            p="${p}."
            if [[ ${#p} -gt 100 ]]; then
                p="."
            fi
            echo -ne "\r  ${CYAN}Installing:${NC} $p"
            sleep 1
        done
        echo ""
        asdf reshim ruby 2>/dev/null
        log_success "Rails $ver installed"
    fi
}

# ============================================================================
# Main
# ============================================================================

main() {
    clear
    echo "=========================================="
    echo "  Rails Dev Environment Setup"
    echo "  For remote development"
    echo "  Always fetches LATEST versions"
    echo "=========================================="
    
    if [[ "$VERBOSE" == "true" ]]; then
        echo -e "${YELLOW}[DEBUG MODE]${NC}\n"
    fi
    
    log_info "Fetching latest versions..."
    local ruby_ver=$(get_latest_ruby)
    local node_ver=$(get_latest_node)
    local asdf_ver=$(get_latest_asdf)
    
    log_info "Targets: asdf $asdf_ver, Ruby $ruby_ver, Node $node_ver"
    log_info "Run with -v for verbose output"
    echo ""
    
    log_info "Step 1/10: System update..."
    update_system || true
    
    log_info "Step 2/10: Essential packages..."
    install_essential_packages || true
    
    log_info "Step 3/10: System config..."
    disable_swap || true
    
    log_info "Step 4/10: Docker..."
    setup_docker || true
    
    log_info "Step 5/10: asdf..."
    install_asdf || true
    
    log_info "Step 6/10: CLI tools..."
    install_cli_tools || true
    
    log_info "Step 7/10: Zsh..."
    setup_zsh || true
    
    log_info "Step 8/10: Ruby..."
    install_ruby || true
    
    log_info "Step 9/10: Node.js..."
    install_nodejs || true
    
    log_info "Step 10/10: Rails..."
    install_rails || true
    
    echo ""
    echo "=========================================="
    echo "  Setup Complete!"
    echo "=========================================="
    log_info "Versions:"
    echo "  asdf: $(asdf version 2>/dev/null | head -n1 || echo 'N/A')"
    echo "  Ruby: $(ruby -v 2>/dev/null | awk '{print $2}' || echo 'N/A')"
    echo "  Node: $(node -v 2>/dev/null || echo 'N/A')"
    echo "  Rails: $(rails -v 2>/dev/null || echo 'N/A')"
    echo "  Docker: $(docker --version 2>/dev/null | awk '{print $3}' | sed 's/,//' || echo 'N/A')"
    echo ""
    echo "SUCCESSES: $SUCCESS_COUNT"
    echo ""
    log_info "Next: exec zsh (then verify: ruby -v && rails -v)"
    log_success "Done!"
}

main "$@"
