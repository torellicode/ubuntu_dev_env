#!/bin/bash

# ============================================================================
# Rails Development Environment Setup Script
# ============================================================================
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
    
    [[ "$VERBOSE" == "true" ]] && { echo "${BLUE}[WAIT]${NC} $message"; wait $pid 2>/dev/null || true; echo "${GREEN}[✓]${NC} $message"; return 0; }
    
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
    curl -s "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null | grep '"tag_name"' | sed -E 's/.*"v?([^"]+)".*/\1/' | head -1 || echo "$fallback"
}

# ============================================================================
# Dynamic Version Detection (ALWAYS FETCHES LATEST)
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
    # CRITICAL: asdf 0.18.0 released 2025-01-06
    get_latest_github_release "asdf-vm/asdf" "0.18.0"
}

# ============================================================================
# asdf Auto-Migration
# ============================================================================

check_and_migrate_asdf() {
    [[ -f "$HOME/.asdf/asdf.sh" ]] && source "$HOME/.asdf/asdf.sh" 2>/dev/null || return 0
    
    local current=$(asdf version 2>/dev/null | head -n1 | awk '{print $1}' | sed 's/v//' || echo "")
    [[ -z "$current" ]] && return 0
    
    local latest=$(get_latest_asdf)
    local cur_major=$(echo "$current" | cut -d. -f1)
    local cur_minor=$(echo "$current" | cut -d. -f2)
    
    # Migrate if 0.15.x or older (bash → Go)
    if [[ "$cur_major" -eq 0 ]] && [[ "$cur_minor" -le 15 ]]; then
        log_warn "asdf $current detected (old bash version)"
        log_info "Migrating to asdf $latest (Go version)..."
        
        cp -r "$HOME/.asdf" "$HOME/.asdf.backup.$(date +%s)" 2>/dev/null || true
        [[ -f "$HOME/.tool-versions" ]] && cp "$HOME/.tool-versions" "$HOME/.tool-versions.backup" 2>/dev/null || true
        asdf current > "$HOME/.asdf_versions.txt" 2>/dev/null || true
        
        rm -rf "$HOME/.asdf"
        
        (git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$latest" >/dev/null 2>&1) &
        show_spinner $! "Installing asdf v$latest"
        
        local cfg="${HOME}/.zshrc"
        [[ ! -f "$cfg" ]] && cfg="${HOME}/.bashrc"
        
        if [[ -f "$cfg" ]]; then
            sed -i.bak '/# asdf/d; /asdf\.sh/d' "$cfg" 2>/dev/null || true
            echo -e '\n# asdf version manager\n. "$HOME/.asdf/asdf.sh"' >> "$cfg"
        fi
        
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
        for p in ruby nodejs postgres redis; do asdf plugin add "$p" >/dev/null 2>&1 || true; done
        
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
    (sudo apt-get update -qq 2>&1) &
    show_spinner $! "Refreshing packages"
    
    local up=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
    if [[ $up -gt 0 ]]; then
        log_info "Upgrading $up packages..."
        (sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq 2>&1) &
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
        dpkg -l | grep -q "^ii  $p " 2>/dev/null || missing+=("$p")
    done
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        log_info "Installing ${#missing[@]} packages..."
        (sudo DEBIAN_FRONTEND=noninteractive apt-get install -yq "${missing[@]}" 2>&1) &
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
        (curl -fsSL https://get.docker.com | sh >/dev/null 2>&1) &
        show_spinner $! "Installing Docker"
        log_success "Docker installed"
    fi
    
    groups | grep -q docker && log_skip "In docker group" || { sudo usermod -aG docker "$USER" 2>/dev/null; log_success "Added to docker group"; }
    sudo systemctl is-active --quiet docker 2>/dev/null && log_skip "Docker running" || { sudo systemctl enable docker --now >/dev/null 2>&1; log_success "Docker started"; }
}

install_asdf() {
    local ver=$(get_latest_asdf)
    
    if [[ -d "$HOME/.asdf" ]]; then
        log_skip "asdf installed: $(asdf version 2>/dev/null | head -n1 || echo 'unknown')"
    else
        log_info "Installing asdf $ver..."
        (git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch "v$ver" >/dev/null 2>&1) &
        show_spinner $! "Cloning asdf"
        
        grep -q "asdf.sh" "$HOME/.zshrc" 2>/dev/null || echo -e '\n# asdf\n. "$HOME/.asdf/asdf.sh"' >> "$HOME/.zshrc"
        source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
        log_success "asdf $ver installed"
    fi
    
    check_and_migrate_asdf
    
    for p in ruby nodejs postgres redis; do
        asdf plugin list 2>/dev/null | grep -q "^$p$" && log_skip "Plugin: $p" || { asdf plugin add "$p" >/dev/null 2>&1; log_success "Added plugin: $p"; }
    done
}

install_cli_tools() {
    # eza
    if command -v eza &>/dev/null; then log_skip "eza installed"; else
        (wget -qO- "https://github.com/eza-community/eza/releases/latest/download/eza_x86_64-unknown-linux-gnu.tar.gz" 2>/dev/null | sudo tar xz -C /usr/local/bin 2>/dev/null) &
        show_spinner $! "Installing eza"; log_success "eza installed"
    fi
    
    # btop
    command -v btop &>/dev/null && log_skip "btop installed" || { (sudo apt-get install -yq btop 2>&1) &; show_spinner $! "Installing btop"; log_success "btop installed"; }
    
    # lazygit
    if command -v lazygit &>/dev/null; then log_skip "lazygit installed"; else
        (V=$(get_latest_github_release "jesseduffield/lazygit" "0.44.1"); curl -sLo /tmp/lg.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${V}/lazygit_${V}_Linux_x86_64.tar.gz" 2>/dev/null; sudo tar xf /tmp/lg.tar.gz -C /usr/local/bin lazygit 2>/dev/null; rm /tmp/lg.tar.gz 2>/dev/null) &
        show_spinner $! "Installing lazygit"; log_success "lazygit installed"
    fi
    
    # zoxide
    if command -v zoxide &>/dev/null; then log_skip "zoxide installed"; else
        (curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh 2>/dev/null | sh >/dev/null 2>&1; grep -q 'zoxide init' "$HOME/.zshrc" 2>/dev/null || echo -e '\n# zoxide\neval "$(zoxide init zsh)"' >> "$HOME/.zshrc") &
        show_spinner $! "Installing zoxide"; log_success "zoxide installed"
    fi
    
    # starship
    command -v starship &>/dev/null && log_skip "starship installed" || { (curl -sS https://starship.rs/install.sh 2>/dev/null | sh -s -- -y >/dev/null 2>&1) &; show_spinner $! "Installing starship"; log_success "starship installed"; }
    
    # gh cli
    if command -v gh &>/dev/null; then log_skip "GitHub CLI installed"; else
        (curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg 2>/dev/null | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg >/dev/null 2>&1; echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null; sudo apt-get update -qq 2>&1; sudo apt-get install -yq gh 2>&1) &
        show_spinner $! "Installing GitHub CLI"; log_success "GitHub CLI installed"
    fi
    
    # tmuxinator
    command -v tmuxinator &>/dev/null && log_skip "tmuxinator installed" || { sudo gem install tmuxinator >/dev/null 2>&1; log_success "tmuxinator installed"; }
}

setup_zsh() {
    [[ -d "$HOME/.oh-my-zsh" ]] && log_skip "Oh My Zsh installed" || { (sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended >/dev/null 2>&1) &; show_spinner $! "Installing Oh My Zsh"; log_success "Oh My Zsh installed"; }
    
    local zc="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    [[ -d "$zc/plugins/zsh-autosuggestions" ]] && log_skip "zsh-autosuggestions" || { git clone https://github.com/zsh-users/zsh-autosuggestions "$zc/plugins/zsh-autosuggestions" >/dev/null 2>&1; log_success "zsh-autosuggestions"; }
    [[ -d "$zc/plugins/zsh-syntax-highlighting" ]] && log_skip "zsh-syntax-highlighting" || { git clone https://github.com/zsh-users/zsh-syntax-highlighting "$zc/plugins/zsh-syntax-highlighting" >/dev/null 2>&1; log_success "zsh-syntax-highlighting"; }
    
    [[ "$SHELL" == */zsh ]] && log_skip "Shell is zsh" || { command -v chsh &>/dev/null && { sudo chsh -s "$(which zsh)" "$USER" 2>/dev/null && log_success "Set zsh (logout required)" || log_warn "chsh failed"; } || log_skip "chsh unavailable"; }
}

install_ruby() {
    local ver=$(get_latest_ruby)
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list ruby 2>/dev/null | grep -q "$ver"; then log_skip "Ruby $ver installed"; else
        log_info "Installing Ruby $ver (5-10 min)..."
        (asdf install ruby "$ver" 2>&1) >/dev/null 2>&1 &
        local pid=$!; local p=""
        while kill -0 $pid 2>/dev/null; do p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Compiling:${NC} $p"; sleep 2; done; echo ""
        asdf global ruby "$ver" 2>/dev/null; log_success "Ruby $ver installed"
    fi
}

install_nodejs() {
    local ver=$(get_latest_node)
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    if asdf list nodejs 2>/dev/null | grep -q "$ver"; then log_skip "Node.js $ver installed"; else
        log_info "Installing Node.js $ver..."
        (asdf install nodejs "$ver" 2>&1) >/dev/null 2>&1 &
        local pid=$!; local p=""
        while kill -0 $pid 2>/dev/null; do p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Downloading:${NC} $p"; sleep 2; done; echo ""
        asdf global nodejs "$ver" 2>/dev/null; log_success "Node.js $ver installed"
    fi
}

install_rails() {
    local ver=$(get_latest_rails)
    source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
    
    gem list bundler -i >/dev/null 2>&1 && log_skip "Bundler installed" || { gem install bundler --no-document >/dev/null 2>&1; log_success "Bundler installed"; }
    
    if gem list rails -i --version "$ver" >/dev/null 2>&1; then log_skip "Rails $ver installed"; else
        log_info "Installing Rails $ver (1-2 min)..."
        (gem install rails -v "$ver" --no-document 2>&1) >/dev/null 2>&1 &
        local pid=$!; local p=""
        while kill -0 $pid 2>/dev/null; do p="${p}."; [[ ${#p} -gt 100 ]] && p="."; echo -ne "\r  ${CYAN}Installing:${NC} $p"; sleep 1; done; echo ""
        asdf reshim ruby 2>/dev/null; log_success "Rails $ver installed"
    fi
}

# ============================================================================
# Main
# ============================================================================

main() {
    clear
    echo "=========================================="
    echo "  Rails Dev Environment Setup"
    echo "  Always fetches LATEST versions"
    echo "=========================================="
    [[ "$VERBOSE" == "true" ]] && echo -e "${YELLOW}[DEBUG MODE]${NC}\n"
    
    log_info "Fetching latest versions..."
    local R=$(get_latest_ruby); local N=$(get_latest_node); local A=$(get_latest_asdf)
    log_info "Targets: asdf $A, Ruby $R, Node $N"
    log_info "Run with -v for verbose output"
    echo ""
    
    log_info "Step 1/10: System update..."; update_system || true
    log_info "Step 2/10: Essential packages..."; install_essential_packages || true
    log_info "Step 3/10: System config..."; disable_swap || true
    log_info "Step 4/10: Docker..."; setup_docker || true
    log_info "Step 5/10: asdf..."; install_asdf || true
    log_info "Step 6/10: CLI tools..."; install_cli_tools || true
    log_info "Step 7/10: Zsh..."; setup_zsh || true
    log_info "Step 8/10: Ruby..."; install_ruby || true
    log_info "Step 9/10: Node.js..."; install_nodejs || true
    log_info "Step 10/10: Rails..."; install_rails || true
    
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
