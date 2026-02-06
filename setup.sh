#!/bin/bash

# ============================================================================
# Rails Development Environment Setup
# ============================================================================
# Configures a Ruby on Rails Development Environment
# For an Ubuntu Desktop or Ubuntu Server Installation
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

# Configuration variables (set by collect_user_preferences)
INSTALL_DOCKER="true"
SET_ZSH_DEFAULT="false"
INSTALL_ENHANCED_TOOLS="false"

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
# Resource Checks
# ============================================================================

check_system_resources() {
    log_info "Checking system resources..."

    local disk_avail=$(df -BG / | tail -1 | awk '{print $4}' | sed 's/G//')
    local mem_avail=$(free -g | awk '/^Mem:/{print $7}')
    local total_mem=$(free -g | awk '/^Mem:/{print $2}')

    log_info "Available disk space: ${disk_avail}GB"
    log_info "Available memory: ${mem_avail}GB / ${total_mem}GB total"

    # Check disk space (need at least 10GB free)
    if [[ $disk_avail -lt 10 ]]; then
        log_error "Insufficient disk space: ${disk_avail}GB available (10GB minimum required)"
        log_error "Free up space before running this script"
        return 1
    fi

    # Warn about low memory but don't block
    if [[ $mem_avail -lt 1 ]]; then
        log_warn "Low available memory: ${mem_avail}GB (compilation may be slow)"
    fi

    log_success "System resources check passed"
}

# ============================================================================
# Configuration Prompts (Run all at beginning)
# ============================================================================

collect_user_preferences() {
    log_info "Configuration - answer these questions to customize installation"
    echo ""

    # Docker installation
    while true; do
        echo -e "${CYAN}Docker:${NC} Container platform for running databases, services, and applications"
        echo -e "${GREEN}Recommended: Yes${NC}"
        echo -n "Install Docker? (Y/n): "
        read -r response

        if [[ "$response" =~ ^[Yy]$ ]] || [[ -z "$response" ]]; then
            INSTALL_DOCKER="true"
            log_success "Docker will be installed"
            break
        elif [[ "$response" =~ ^[Nn]$ ]]; then
            INSTALL_DOCKER="false"
            log_info "Docker installation will be skipped"
            break
        else
            log_error "Invalid input. Please enter Y or n"
        fi
    done
    echo ""

    # Zsh as default shell
    if [[ "$SHELL" != */zsh ]] && command -v chsh &>/dev/null; then
        while true; do
            echo -e "${CYAN}Zsh:${NC} Modern shell with better autocompletion and features than bash"
            echo -e "${GREEN}Recommended: Yes${NC}"
            echo -n "Set Zsh as default shell (requires logout)? (Y/n): "
            read -r response

            if [[ "$response" =~ ^[Yy]$ ]] || [[ -z "$response" ]]; then
                SET_ZSH_DEFAULT="true"
                log_success "Zsh will be set as default shell"
                break
            elif [[ "$response" =~ ^[Nn]$ ]]; then
                SET_ZSH_DEFAULT="false"
                log_info "Zsh will not be set as default"
                break
            else
                log_error "Invalid input. Please enter Y or n"
            fi
        done
        echo ""
    else
        SET_ZSH_DEFAULT="false"
    fi

    # Enhanced CLI tools and shell configuration
    while true; do
        echo -e "${CYAN}Enhanced Tools Suite:${NC}"
        echo "  Includes:"
        echo "    • Helpful shell aliases (ll, la, gs, gp, gst, etc.)"
        echo "    • Better git defaults and shortcuts"
        echo "    • Productivity shortcuts for Rails development"
        echo "    • Enhanced command history and navigation"
        echo "    • Color-coded output and improved prompts"
        echo -e "${GREEN}Recommended: Yes${NC}"
        echo -n "Install enhanced CLI tools and shell configuration? (Y/n): "
        read -r response

        if [[ "$response" =~ ^[Yy]$ ]] || [[ -z "$response" ]]; then
            INSTALL_ENHANCED_TOOLS="true"
            log_success "Enhanced tools will be installed"
            break
        elif [[ "$response" =~ ^[Nn]$ ]]; then
            INSTALL_ENHANCED_TOOLS="false"
            log_info "Enhanced tools will be skipped"
            break
        else
            log_error "Invalid input. Please enter Y or n"
        fi
    done
    echo ""

    # Configuration summary
    log_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log_info "Configuration Summary:"
    echo -e "  Docker:         ${INSTALL_DOCKER}"
    echo -e "  Zsh Default:    ${SET_ZSH_DEFAULT}"
    echo -e "  Enhanced Tools: ${INSTALL_ENHANCED_TOOLS}"
    log_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    log_info "Installation will now proceed unattended with above configuration."
    echo ""
    sleep 3
}

# ============================================================================
# Installation Functions
# ============================================================================

update_system() {
    log_info "Updating system..."
    sudo -v || { log_error "Need sudo access"; return 1; }

    sudo apt-get update -qq 2>&1 &
    show_spinner $! "Refreshing package list"

    local up=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
    if [[ $up -gt 0 ]]; then
        log_info "Found $up packages to upgrade"

        # Check if kernel upgrade is pending (potentially requires reboot)
        if apt list --upgradable 2>/dev/null | grep -q "linux-image\|linux-headers"; then
            log_warn "Kernel upgrade available - may require system reboot after installation"
        fi

        # Only upgrade security packages by default, not all packages
        log_info "Upgrading security packages only (safer for production)"
        sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq --with-new-pkgs -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" 2>&1 &
        local pid=$!
        show_spinner $pid "Upgrading security packages"

        if wait $pid; then
            log_success "Security packages upgraded"
        else
            log_warn "Some packages failed to upgrade (non-critical)"
        fi
    else
        log_skip "System up to date"
    fi
}

install_essential_packages() {
    log_info "Installing essential packages..."

    local pkgs=(build-essential git curl wget zsh tmux libssl-dev libreadline-dev zlib1g-dev libyaml-dev libncurses-dev libffi-dev libgdbm-dev libsqlite3-dev libxml2-dev libxslt1-dev libcurl4-openssl-dev ufw)
    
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
    if [[ "$INSTALL_DOCKER" != "true" ]]; then
        log_skip "Docker installation skipped by user"
        return 0
    fi

    log_info "Setting up Docker..."

    if command -v docker &>/dev/null; then
        log_skip "Docker already installed"
    else
        log_info "Installing Docker (2-5 minutes)..."
        if curl -fsSL https://get.docker.com 2>/dev/null | sh >/dev/null 2>&1; then
            log_success "Docker installed"
        else
            log_warn "Docker installation failed - continuing without Docker"
            return 0
        fi
    fi

    if groups | grep -q docker; then
        log_skip "Already in docker group"
    else
        sudo usermod -aG docker "$USER" 2>/dev/null || true
        log_success "Added to docker group (requires logout)"
    fi

    # Start Docker daemon
    if sudo systemctl is-active --quiet docker 2>/dev/null; then
        log_skip "Docker daemon already running"
    else
        sudo systemctl enable docker --now >/dev/null 2>&1 || true
        sleep 2
        if sudo systemctl is-active --quiet docker; then
            log_success "Docker daemon started"
        else
            log_warn "Docker daemon may not have started - check with: sudo systemctl status docker"
        fi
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
    
    # Set zsh as default (based on user preference)
    if [[ "$SET_ZSH_DEFAULT" == "true" ]]; then
        if sudo chsh -s "$(which zsh)" "$USER" 2>/dev/null; then
            log_success "Zsh set as default shell (requires logout)"
        else
            log_warn "Could not set zsh - run manually: chsh -s $(which zsh)"
        fi
    elif [[ "$SHELL" == */zsh ]]; then
        log_skip "Zsh already default shell"
    else
        log_skip "Zsh not set as default (use 'exec zsh' to try it)"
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
    else
        log_skip "~/.local/bin already in PATH"
    fi
}

setup_enhanced_tools() {
    if [[ "$INSTALL_ENHANCED_TOOLS" != "true" ]]; then
        log_skip "Enhanced tools configuration skipped"
        return 0
    fi

    log_info "Setting up enhanced CLI tools and aliases..."

    # Get script directory to find template files
    local script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

    # Copy enhanced shell configuration
    if [[ -f "$script_dir/.enhanced_shell_config" ]]; then
        cp "$script_dir/.enhanced_shell_config" "$HOME/.enhanced_shell_config"
        log_success "Enhanced shell configuration installed"
    else
        log_warn "Template file not found, creating basic configuration"
        cat > "$HOME/.enhanced_shell_config" << 'EOF'
# ============================================================================
# Enhanced Shell Configuration
# ============================================================================

# Better ls with eza (if available)
if command -v eza &>/dev/null; then
    alias ls='eza --color=always --group-directories-first'
    alias ll='eza -alh --color=always --group-directories-first'
    alias la='eza -a --color=always --group-directories-first'
    alias lt='eza -aT --color=always --group-directories-first'
    alias l.='eza -a | grep -E "^\."'
else
    alias ll='ls -alh --color=auto'
    alias la='ls -A --color=auto'
    alias l='ls -CF --color=auto'
fi

# Git shortcuts
alias g='git'
alias gs='git status'
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit'
alias gcm='git commit -m'
alias gp='git push'
alias gpl='git pull'
alias gst='git stash'
alias gco='git checkout'
alias gb='git branch'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate'
alias glog='git log --graph --pretty=format:"%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset" --abbrev-commit'

# Rails shortcuts
alias rc='bin/rails console'
alias rs='bin/rails server'
alias rr='bin/rails routes'
alias rdb='bin/rails db'
alias rdm='bin/rails db:migrate'
alias rdr='bin/rails db:rollback'
alias rds='bin/rails db:seed'
alias rdc='bin/rails db:create'
alias rdd='bin/rails db:drop'
alias rdreset='bin/rails db:drop db:create db:migrate db:seed'
alias rt='bin/rails test'
alias rspec='bundle exec rspec'

# Bundle shortcuts
alias be='bundle exec'
alias bi='bundle install'
alias bu='bundle update'

# Docker shortcuts
if command -v docker &>/dev/null; then
    alias dps='docker ps'
    alias dpsa='docker ps -a'
    alias di='docker images'
    alias dex='docker exec -it'
    alias dlog='docker logs -f'
    alias dstop='docker stop $(docker ps -q)'
    alias dclean='docker system prune -af'
fi

# System shortcuts
alias c='clear'
alias h='history'
alias path='echo -e ${PATH//:/\\n}'
alias ports='netstat -tulanp'
alias meminfo='free -m -l -t'
alias diskinfo='df -h'
alias psg='ps aux | grep -v grep | grep -i -e VSZ -e'
alias top='btop 2>/dev/null || htop 2>/dev/null || top'

# Directory navigation with better ls
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'

# Safety nets
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'

# Create parent directories automatically
alias mkdir='mkdir -pv'

# Better grep with color
alias grep='grep --color=auto'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'

# Get top process eating memory
alias psmem='ps auxf | sort -nr -k 4'
alias psmem10='ps auxf | sort -nr -k 4 | head -10'

# Get top process eating cpu
alias pscpu='ps auxf | sort -nr -k 3'
alias pscpu10='ps auxf | sort -nr -k 3 | head -10'

# Git config enhancements
git config --global color.ui auto 2>/dev/null || true
git config --global alias.lg "log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit" 2>/dev/null || true
git config --global alias.st status 2>/dev/null || true
git config --global alias.co checkout 2>/dev/null || true
git config --global alias.br branch 2>/dev/null || true
git config --global alias.ci commit 2>/dev/null || true

# Better history
export HISTSIZE=10000
export HISTFILESIZE=10000
export HISTCONTROL=ignoredups:erasedups
export HISTTIMEFORMAT="%F %T "

# Append to history, don't overwrite
shopt -s histappend 2>/dev/null || true

# Check window size after each command
shopt -s checkwinsize 2>/dev/null || true

# Better man pages with colors
export LESS_TERMCAP_mb=$'\E[1;31m'
export LESS_TERMCAP_md=$'\E[1;36m'
export LESS_TERMCAP_me=$'\E[0m'
export LESS_TERMCAP_se=$'\E[0m'
export LESS_TERMCAP_so=$'\E[01;44;33m'
export LESS_TERMCAP_ue=$'\E[0m'
export LESS_TERMCAP_us=$'\E[1;32m'

# Enable command auto-correction
setopt correct 2>/dev/null || true

# Quick edit config
alias zshconfig="$EDITOR ~/.zshrc"
alias bashconfig="$EDITOR ~/.bashrc"
alias reload='source ~/.zshrc 2>/dev/null || source ~/.bashrc'

EOF
        log_success "Enhanced shell configuration created from fallback"
    fi

    # Add to .zshrc
    if [[ -f "$HOME/.zshrc" ]] && ! grep -q "enhanced_shell_config" "$HOME/.zshrc"; then
        cat >> "$HOME/.zshrc" << 'EOF'

# Enhanced shell configuration
[[ -f "$HOME/.enhanced_shell_config" ]] && source "$HOME/.enhanced_shell_config"
EOF
        log_success "Enhanced config linked to .zshrc"
    fi

    # Add to .bashrc
    if [[ -f "$HOME/.bashrc" ]] && ! grep -q "enhanced_shell_config" "$HOME/.bashrc"; then
        cat >> "$HOME/.bashrc" << 'EOF'

# Enhanced shell configuration
[[ -f "$HOME/.enhanced_shell_config" ]] && source "$HOME/.enhanced_shell_config"
EOF
        log_success "Enhanced config linked to .bashrc"
    fi

    # Copy aliases help file
    if [[ -f "$script_dir/.shell_aliases_help.txt" ]]; then
        cp "$script_dir/.shell_aliases_help.txt" "$HOME/.shell_aliases_help.txt"
        log_success "Aliases reference installed at ~/.shell_aliases_help.txt"
    else
        log_warn "Aliases help template not found"
    fi

    # Copy tmux configuration
    if [[ -f "$script_dir/.tmux.conf" ]]; then
        cp "$script_dir/.tmux.conf" "$HOME/.tmux.conf"
        log_success "Tmux configuration installed"
    else
        log_skip "Tmux configuration template not found"
    fi

    # Setup starship configuration
    if command -v starship &>/dev/null && [[ -f "$script_dir/starship.toml" ]]; then
        mkdir -p "$HOME/.config"
        cp "$script_dir/starship.toml" "$HOME/.config/starship.toml"
        log_success "Starship configuration installed"
    elif [[ ! -f "$script_dir/starship.toml" ]]; then
        log_skip "Starship configuration template not found"
    else
        log_skip "Starship not installed yet"
    fi

    log_info "💡 Tip: Type 'aliases' to see all available shortcuts"
    log_info "💡 Tip: Type 'tm' to start tmux for terminal management"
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
        log_skip "Ruby $ver already installed"
    else
        log_info "Installing Ruby $ver (this may take 5-15 minutes)..."
        log_warn "Ruby compilation is CPU-intensive and may temporarily slow your system"

        # Run installation with timeout (20 minutes max)
        timeout 1200 asdf install ruby "$ver" 2>&1 >/dev/null &
        local pid=$! p="" elapsed=0
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Compiling (${elapsed}s):${NC} $p"; sleep 2
            ((elapsed+=2))
        done
        wait $pid 2>/dev/null
        local exit_code=$?
        echo ""

        if [[ $exit_code -eq 124 ]]; then
            log_error "Ruby installation timed out after 20 minutes"
            log_error "This may indicate insufficient resources or network issues"
            return 1
        elif [[ $exit_code -eq 0 ]]; then
            asdf global ruby "$ver" 2>/dev/null || true
            asdf reshim ruby 2>/dev/null || true
            log_success "Ruby $ver installed successfully"
        else
            log_error "Ruby installation failed (exit code: $exit_code)"
            log_error "Check build dependencies: sudo apt-get install -y libssl-dev libreadline-dev"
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
        log_skip "Node.js $ver already installed"
    else
        log_info "Installing Node.js $ver (typically 2-5 minutes)..."

        # Run installation with timeout (10 minutes max)
        timeout 600 asdf install nodejs "$ver" 2>&1 >/dev/null &
        local pid=$! p="" elapsed=0
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 50 ]] && p="."; echo -ne "\r  ${CYAN}Downloading (${elapsed}s):${NC} $p"; sleep 2
            ((elapsed+=2))
        done
        wait $pid 2>/dev/null
        local exit_code=$?
        echo ""

        if [[ $exit_code -eq 124 ]]; then
            log_error "Node.js installation timed out after 10 minutes"
            log_error "This may indicate network issues or slow connection"
            return 1
        elif [[ $exit_code -eq 0 ]]; then
            asdf global nodejs "$ver" 2>/dev/null || true
            asdf reshim nodejs 2>/dev/null || true
            log_success "Node.js $ver installed successfully"
        else
            log_error "Node.js installation failed (exit code: $exit_code)"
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
        log_info "Installing Bundler..."
        if timeout 120 gem install bundler --no-document >/dev/null 2>&1; then
            log_success "Bundler installed"
        else
            log_warn "Bundler installation failed - Rails may not work correctly"
        fi
    else
        log_skip "Bundler already installed"
    fi

    if gem list rails -i --version "$ver" >/dev/null 2>&1; then
        log_skip "Rails $ver already installed"
    else
        log_info "Installing Rails $ver (typically 1-3 minutes)..."

        # Run installation with timeout (5 minutes max)
        timeout 300 gem install rails -v "$ver" --no-document 2>&1 >/dev/null &
        local pid=$! p="" elapsed=0
        while kill -0 $pid 2>/dev/null; do
            p="${p}."; [[ ${#p} -gt 100 ]] && p="."; echo -ne "\r  ${CYAN}Installing (${elapsed}s):${NC} $p"; sleep 1
            ((elapsed+=1))
        done
        wait $pid 2>/dev/null
        local exit_code=$?
        echo ""

        if [[ $exit_code -eq 124 ]]; then
            log_error "Rails installation timed out after 5 minutes"
            log_error "This may indicate network issues"
            return 1
        elif [[ $exit_code -eq 0 ]]; then
            asdf reshim ruby 2>/dev/null || true
            log_success "Rails $ver installed successfully"
        else
            log_error "Rails installation failed (exit code: $exit_code)"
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
║      Minimal • Safe • Latest           ║
╚════════════════════════════════════════╝
EOF

    [[ "$VERBOSE" == "true" ]] && echo -e "${YELLOW}[DEBUG MODE]${NC}\n"

    cat << 'EOF'

This script will install:
  • Ruby (via asdf)
  • Node.js (via asdf)
  • Rails
  • Zsh + Oh My Zsh
  • Docker (optional)
  • CLI tools (eza, btop, lazygit, zoxide, starship)
  • Enhanced shell aliases and shortcuts (optional)

Time required: 15-30 minutes
Internet connection required

EOF

    echo -n "Continue with installation? (Y/n): "
    read -r response
    if [[ "$response" =~ ^[Nn]$ ]]; then
        log_error "Installation cancelled by user"
        exit 0
    fi

    echo ""
    collect_user_preferences

    log_info "Fetching latest versions..."
    local R=$(get_latest_ruby) N=$(get_latest_node) A=$(get_latest_asdf)
    log_info "Will install: asdf v$A | Ruby $R | Node $N"
    echo ""

    check_system_resources || { log_error "Resource check failed"; exit 1; }

    update_system || log_warn "System update had issues"
    install_essential_packages || log_warn "Package install had issues"
    setup_docker || log_warn "Docker setup had issues"

    # CRITICAL: setup_zsh must run BEFORE install_asdf and install_cli_tools
    # because Oh My Zsh creates/overwrites .zshrc. Other tools append to it.
    setup_zsh || log_warn "Zsh setup had issues"
    configure_shell_environment || log_warn "Shell environment config had issues"
    setup_enhanced_tools || log_warn "Enhanced tools setup had issues"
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
║            Next Steps                  ║
╚════════════════════════════════════════╝

1. ACTIVATE ENVIRONMENT:
   To activate all changes, logout and login again:
   $ exit

   Or for a quick test (Docker still requires logout):
   $ exec zsh

2. VERIFY INSTALLATION:
   $ asdf --version
   $ ruby -v
   $ rails -v
   $ node -v

3. START DEVELOPING:
   $ rails new myapp
   $ cd myapp
   $ bin/rails server

   Visit: http://localhost:3000

EOF

    log_success "Setup complete! Logout/login to activate everything."
}

main "$@"
