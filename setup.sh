#!/bin/bash

# Rails Development Environment Setup Script
# Production-grade with comprehensive error tracking
# Idempotent - Safe to run multiple times

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# Error tracking arrays
declare -a ERRORS=()
declare -a WARNINGS=()
declare -a SUCCESSES=()

# Spinner for long operations
spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='|/-\'
    while ps -p $pid > /dev/null 2>&1; do
        local temp=${spinstr#?}
        printf " [%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
    SUCCESSES+=("$1")
}

log_skip() {
    echo -e "${CYAN}[SKIP]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[⚠]${NC} $1"
    WARNINGS+=("$1")
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
    ERRORS+=("$1")
}

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
    log_error "Do not run as root. Run as your regular user."
    exit 1
fi

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Fetch latest stable versions dynamically
log_info "Fetching latest stable versions..."

# Get latest Ruby stable (3.4.x series)
RUBY_VERSION=$(curl -s https://www.ruby-lang.org/en/downloads/ 2>/dev/null | grep -oP 'Ruby \K3\.\d+\.\d+' | head -1)
[ -z "$RUBY_VERSION" ] && RUBY_VERSION="3.4.1"  # Fallback

# Get latest Node.js LTS
NODEJS_VERSION=$(curl -s https://nodejs.org/dist/index.json 2>/dev/null | grep -oP '"version":"v\K[0-9]+\.[0-9]+\.[0-9]+' | head -1)
[ -z "$NODEJS_VERSION" ] && NODEJS_VERSION="22.12.0"  # Fallback

# Rails version (latest stable)
RAILS_VERSION="8.1.2"  # Rails versions are more stable, can hardcode latest

echo ""
echo "=========================================="
echo "  Rails Development Environment Setup"
echo "=========================================="
echo ""
log_info "Target: Ruby ${RUBY_VERSION}, Node.js ${NODEJS_VERSION}"
log_info "Idempotent - safe to run multiple times"
echo ""

# ============================================================================
# SYSTEM UPDATES
# ============================================================================

log_info "Checking system updates..."
sudo apt update -qq 2>/dev/null

UPGRADABLE=$(apt list --upgradable 2>/dev/null | grep -c upgradable || true)
if [ "$UPGRADABLE" -gt 1 ]; then
    log_info "Upgrading ${UPGRADABLE} packages..."
    sudo apt upgrade -y 2>&1 | grep -v "^Reading\|^Building\|^Calculating" || true
    log_success "System upgraded ($UPGRADABLE packages)"
else
    log_skip "System up to date"
fi

# ============================================================================
# ESSENTIAL PACKAGES
# ============================================================================

log_info "Checking essential packages..."

ESSENTIAL_PACKAGES=(
    build-essential curl wget git vim zsh tmux htop ncdu ripgrep fzf bat jq tree unzip
    software-properties-common apt-transport-https ca-certificates gnupg lsb-release
    libssl-dev libreadline-dev zlib1g-dev autoconf bison libyaml-dev libncurses5-dev
    libffi-dev libgdbm-dev libpq-dev libsqlite3-dev libxml2-dev libxslt1-dev
    libcurl4-openssl-dev libxext6 libxrender1 libxtst6 libxi6 libfreetype6
)

MISSING_PACKAGES=()
for package in "${ESSENTIAL_PACKAGES[@]}"; do
    if ! dpkg -l 2>/dev/null | grep -q "^ii  $package "; then
        MISSING_PACKAGES+=("$package")
    fi
done

if [ ${#MISSING_PACKAGES[@]} -gt 0 ]; then
    log_info "Installing ${#MISSING_PACKAGES[@]} packages..."
    if sudo apt install -y "${MISSING_PACKAGES[@]}" 2>&1 | grep -v "^Reading\|^Building\|^Selecting"; then
        log_success "Installed ${#MISSING_PACKAGES[@]} packages"
    else
        log_error "Failed to install some packages"
    fi
else
    log_skip "All essential packages installed"
fi

# qemu-guest-agent (optional for Proxmox)
if ! dpkg -l 2>/dev/null | grep -q "^ii  qemu-guest-agent "; then
    sudo apt install -y qemu-guest-agent 2>/dev/null || true
fi
sudo systemctl enable qemu-guest-agent 2>/dev/null || true
sudo systemctl start qemu-guest-agent 2>/dev/null || true

# ============================================================================
# SWAP CONFIGURATION
# ============================================================================

if swapon --show | grep -q .; then
    log_info "Disabling swap..."
    sudo swapoff -a
    sudo sed -i '/swap/d' /etc/fstab
    log_success "Swap disabled"
else
    log_skip "Swap already disabled"
fi

# ============================================================================
# DOCKER
# ============================================================================

if command -v docker &> /dev/null; then
    log_skip "Docker installed: $(docker --version 2>/dev/null | cut -d' ' -f3 | tr -d ',')"
else
    log_info "Installing Docker..."
    
    sudo mkdir -p /etc/apt/keyrings
    if [ ! -f /etc/apt/keyrings/docker.gpg ]; then
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg 2>/dev/null | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg 2>/dev/null
    fi
    
    if [ ! -f /etc/apt/sources.list.d/docker.list ]; then
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    fi
    
    sudo apt update -qq 2>/dev/null
    if sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>&1 | grep -v "^Reading\|^Building"; then
        log_success "Docker installed"
    else
        log_error "Docker installation failed"
    fi
fi

# Docker group membership
if ! groups $USER | grep -q docker; then
    log_info "Adding $USER to docker group..."
    sudo usermod -aG docker $USER
    log_success "Added to docker group"
    log_warning "Docker group requires logout/login OR run: newgrp docker"
else
    log_skip "Already in docker group"
fi

# Enable Docker service
if ! systemctl is-active --quiet docker; then
    sudo systemctl enable docker 2>/dev/null
    sudo systemctl start docker 2>/dev/null
    log_success "Docker service started"
else
    log_skip "Docker service running"
fi

# Fix Docker permissions for current session
if ! docker ps &>/dev/null; then
    log_info "Activating docker group for current session..."
    if newgrp docker <<EOF
exit
EOF
    then
        log_success "Docker group activated"
    else
        log_warning "Run 'newgrp docker' or logout/login to use Docker"
    fi
fi

# ============================================================================
# ASDF VERSION MANAGER (v0.16+ COMPATIBLE)
# ============================================================================

# Remove old Bash-based asdf if present
if [ -d "$HOME/.asdf" ] && [ -f "$HOME/.asdf/asdf.sh" ]; then
    ASDF_CURRENT=$(cd "$HOME/.asdf" && git describe --tags 2>/dev/null | sed 's/^v//' || echo "unknown")
    
    # Check if it's the old Bash version (< 0.16)
    if [[ "$ASDF_CURRENT" =~ ^0\.(1[0-5]|[0-9])\. ]] || [ "$ASDF_CURRENT" = "unknown" ]; then
        log_info "Removing old Bash-based asdf (v${ASDF_CURRENT})..."
        
        # Backup .tool-versions files
        find ~ -name ".tool-versions" -type f 2>/dev/null | while read -r file; do
            cp "$file" "${file}.backup"
        done
        
        # Remove old asdf
        rm -rf "$HOME/.asdf"
        
        # Clean up shell configs
        sed -i '/asdf\.sh/d' "$HOME/.bashrc" 2>/dev/null || true
        sed -i '/asdf\.bash/d' "$HOME/.bashrc" 2>/dev/null || true
        sed -i '/asdf\.sh/d' "$HOME/.zshrc" 2>/dev/null || true
        
        log_success "Removed old asdf"
    fi
fi

# Install new asdf (v0.16+ Go-based)
if ! command -v asdf &> /dev/null; then
    log_info "Installing asdf v0.16+ (Go-based)..."
    echo -n "  Downloading: "
    
    # Download and install asdf binary
    ASDF_VERSION="0.18.0"
    ASDF_ARCH="linux-amd64"
    ASDF_URL="https://github.com/asdf-vm/asdf/releases/download/v${ASDF_VERSION}/asdf-v${ASDF_VERSION}-${ASDF_ARCH}.tar.gz"
    
    mkdir -p "$HOME/.asdf"
    if curl -fsSL "$ASDF_URL" 2>/dev/null | tar -xz -C "$HOME/.asdf" 2>/dev/null; then
        echo "✓"
        
        # Add to PATH
        if ! grep -q '.asdf/bin' "$HOME/.bashrc" 2>/dev/null; then
            echo '' >> "$HOME/.bashrc"
            echo '# asdf version manager' >> "$HOME/.bashrc"
            echo 'export PATH="$HOME/.asdf/bin:$PATH"' >> "$HOME/.bashrc"
            echo 'eval "$(asdf activate bash)"' >> "$HOME/.bashrc"
        fi
        
        # Add to current session
        export PATH="$HOME/.asdf/bin:$PATH"
        eval "$(asdf activate bash 2>/dev/null)" || true
        
        log_success "asdf v${ASDF_VERSION} installed"
    else
        echo "✗"
        log_error "Failed to install asdf"
    fi
else
    ASDF_VER=$(asdf version 2>/dev/null | grep -oP '\d+\.\d+\.\d+' | head -1)
    log_skip "asdf already installed: v${ASDF_VER}"
fi

# Ensure asdf is in PATH for this session
export PATH="$HOME/.asdf/bin:$PATH"
eval "$(asdf activate bash 2>/dev/null)" || source "$HOME/.asdf/asdf.sh" 2>/dev/null || true

# Add asdf plugins silently
for plugin in ruby nodejs postgres redis; do
    if ! asdf plugin list 2>/dev/null | grep -q "^${plugin}$"; then
        asdf plugin add $plugin &>/dev/null && log_success "Added asdf plugin: $plugin" || log_warning "Failed to add plugin: $plugin"
    else
        log_skip "asdf plugin exists: $plugin"
    fi
done

# ============================================================================
# MODERN CLI TOOLS
# ============================================================================

# eza
if ! command -v eza &> /dev/null; then
    log_info "Installing eza..."
    sudo mkdir -p /etc/apt/keyrings 2>/dev/null
    wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc 2>/dev/null | sudo gpg --dearmor -o /etc/apt/keyrings/gierens.gpg 2>/dev/null || true
    echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | sudo tee /etc/apt/sources.list.d/gierens.list > /dev/null
    sudo apt update -qq 2>/dev/null && sudo apt install -y eza 2>/dev/null && log_success "eza installed" || log_error "eza install failed"
else
    log_skip "eza installed"
fi

# btop
command -v btop &> /dev/null && log_skip "btop installed" || { sudo apt install -y btop 2>/dev/null && log_success "btop installed" || log_error "btop install failed"; }

# lazygit
if ! command -v lazygit &> /dev/null; then
    log_info "Installing lazygit..."
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" 2>/dev/null | grep -Po '"tag_name": "v\K[^"]*')
    if [ -n "$LAZYGIT_VERSION" ]; then
        curl -Lo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz" 2>/dev/null
        tar xf /tmp/lazygit.tar.gz -C /tmp 2>/dev/null && sudo install /tmp/lazygit /usr/local/bin 2>/dev/null
        rm -f /tmp/lazygit /tmp/lazygit.tar.gz
        log_success "lazygit installed"
    else
        log_error "lazygit install failed"
    fi
else
    log_skip "lazygit installed"
fi

# zoxide
if ! command -v zoxide &> /dev/null; then
    log_info "Installing zoxide..."
    curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh 2>/dev/null | bash &>/dev/null && log_success "zoxide installed" || log_error "zoxide install failed"
else
    log_skip "zoxide installed"
fi

# starship
if ! command -v starship &> /dev/null; then
    log_info "Installing starship..."
    curl -sS https://starship.rs/install.sh 2>/dev/null | sh -s -- -y &>/dev/null && log_success "starship installed" || log_error "starship install failed"
else
    log_skip "starship installed"
fi

# GitHub CLI
if ! command -v gh &> /dev/null; then
    log_info "Installing GitHub CLI..."
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg 2>/dev/null | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg 2>/dev/null
    sudo chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg 2>/dev/null
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
    sudo apt update -qq 2>/dev/null && sudo apt install -y gh 2>/dev/null && log_success "GitHub CLI installed" || log_error "gh install failed"
else
    log_skip "GitHub CLI installed"
fi

# tmuxinator
if ! command -v tmuxinator &> /dev/null; then
    sudo apt install -y ruby-full 2>/dev/null
    sudo gem install tmuxinator 2>/dev/null && log_success "tmuxinator installed" || log_error "tmuxinator install failed"
else
    log_skip "tmuxinator installed"
fi

# ============================================================================
# ZSH AND OH MY ZSH
# ============================================================================

if [ ! -d "$HOME/.oh-my-zsh" ]; then
    log_info "Installing Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended &>/dev/null && log_success "Oh My Zsh installed" || log_error "Oh My Zsh install failed"
else
    log_skip "Oh My Zsh installed"
fi

# Plugins
[ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions" ] && {
    git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions -q 2>/dev/null && log_success "zsh-autosuggestions installed" || log_error "zsh-autosuggestions failed"
} || log_skip "zsh-autosuggestions installed"

[ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting" ] && {
    git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting -q 2>/dev/null && log_success "zsh-syntax-highlighting installed" || log_error "zsh-syntax-highlighting failed"
} || log_skip "zsh-syntax-highlighting installed"

# Change shell
[ "$SHELL" != "$(which zsh)" ] && { chsh -s $(which zsh) && log_success "Shell changed to zsh" || log_warning "Shell change requires password"; } || log_skip "Shell already zsh"

# ============================================================================
# DOTFILES
# ============================================================================

log_info "Installing dotfiles..."

# Map source files (without dot) to destination files (with dot)
declare -A DOTFILES=(
    ["zshrc"]=".zshrc"
    ["tmux.conf"]=".tmux.conf"
    ["gitconfig"]=".gitconfig"
    ["vimrc"]=".vimrc"
)

for src in "${!DOTFILES[@]}"; do
    dest="${DOTFILES[$src]}"
    if [ -f "$SCRIPT_DIR/dotfiles/$src" ]; then
        [ -f "$HOME/$dest" ] && [ ! "$(cmp -s "$SCRIPT_DIR/dotfiles/$src" "$HOME/$dest")" ] && cp "$HOME/$dest" "$HOME/${dest}.backup.$(date +%Y%m%d_%H%M%S)"
        cp "$SCRIPT_DIR/dotfiles/$src" "$HOME/$dest" && log_success "Installed $dest"
    else
        log_warning "dotfiles/$src not found"
    fi
done

[ -f "$SCRIPT_DIR/dotfiles/starship.toml" ] && { mkdir -p "$HOME/.config"; cp "$SCRIPT_DIR/dotfiles/starship.toml" "$HOME/.config/starship.toml"; log_success "starship.toml installed"; }
[ -f "$SCRIPT_DIR/dotfiles/rails.yml" ] && { mkdir -p "$HOME/.config/tmuxinator"; cp "$SCRIPT_DIR/dotfiles/rails.yml" "$HOME/.config/tmuxinator/rails.yml"; log_success "tmuxinator template installed"; }

# ============================================================================
# RUBY
# ============================================================================

if asdf list ruby 2>/dev/null | grep -q "$RUBY_VERSION"; then
    log_skip "Ruby $RUBY_VERSION installed"
    asdf global ruby $RUBY_VERSION 2>/dev/null
else
    log_info "Installing Ruby $RUBY_VERSION (5-10 min)..."
    echo -n "  Progress: "
    if asdf install ruby $RUBY_VERSION 2>&1 | while read line; do echo -n "."; done; then
        asdf global ruby $RUBY_VERSION
        echo ""
        log_success "Ruby $RUBY_VERSION installed"
    else
        echo ""
        log_error "Ruby install failed"
    fi
fi

# Ensure asdf Ruby is active in current shell
eval "$(asdf activate bash 2>/dev/null)" || source "$HOME/.asdf/asdf.sh" 2>/dev/null || true
export PATH="$HOME/.asdf/shims:$PATH"

# Verify we're using asdf Ruby
ACTIVE_RUBY=$(which ruby 2>/dev/null)
if [[ "$ACTIVE_RUBY" != *".asdf"* ]]; then
    log_warning "Not using asdf Ruby, activating..."
    export PATH="$HOME/.asdf/shims:$HOME/.asdf/bin:$PATH"
    eval "$(asdf activate bash 2>/dev/null)" || true
fi

# ============================================================================
# NODE.JS
# ============================================================================

if asdf list nodejs 2>/dev/null | grep -q "$NODEJS_VERSION"; then
    log_skip "Node.js $NODEJS_VERSION installed"
    asdf global nodejs $NODEJS_VERSION 2>/dev/null
else
    log_info "Installing Node.js $NODEJS_VERSION..."
    echo -n "  Progress: "
    if asdf install nodejs $NODEJS_VERSION 2>&1 | while read line; do echo -n "."; done; then
        asdf global nodejs $NODEJS_VERSION
        echo ""
        log_success "Node.js $NODEJS_VERSION installed"
    else
        echo ""
        log_error "Node.js install failed"
    fi
fi

asdf reshim ruby 2>/dev/null || true
asdf reshim nodejs 2>/dev/null || true

# ============================================================================
# BUNDLER & RAILS
# ============================================================================

# Final check - ensure asdf Ruby is active
RUBY_PATH=$(which ruby 2>/dev/null)
log_info "Using Ruby: $RUBY_PATH"

if [[ "$RUBY_PATH" != *".asdf"* ]]; then
    log_error "asdf Ruby not active! Using system Ruby instead."
    log_error "Run: exec zsh (then re-run this script)"
    ERRORS+=("asdf Ruby not active - restart shell required")
else
    # Install Bundler
    if gem list bundler -i &>/dev/null; then
        log_skip "Bundler installed"
    else
        log_info "Installing Bundler..."
        if gem install bundler --no-document 2>&1 | grep -v "Fetching\|Successfully"; then
            asdf reshim ruby
            log_success "Bundler installed"
        else
            log_error "Bundler install failed"
        fi
    fi

    # Install Rails
    if gem list rails -i &>/dev/null; then
        INSTALLED_RAILS=$(rails --version 2>/dev/null | grep -oP '\d+\.\d+\.\d+')
        log_skip "Rails $INSTALLED_RAILS installed"
    else
        log_info "Installing Rails $RAILS_VERSION..."
        echo -n "  Progress: "
        if gem install rails --no-document 2>&1 | while read line; do 
            echo "$line" | grep -q "ERROR" && echo "$line" >> /tmp/rails_error.log
            echo -n "."
        done; then
            if [ -f /tmp/rails_error.log ]; then
                echo ""
                log_error "Rails install failed: $(cat /tmp/rails_error.log | head -1)"
                rm -f /tmp/rails_error.log
            else
                asdf reshim ruby
                echo ""
                log_success "Rails $RAILS_VERSION installed"
            fi
        else
            echo ""
            log_error "Rails install failed - check permissions"
        fi
    fi
fi

# ============================================================================
# DOCKER SERVICES
# ============================================================================

DOCKER_DIR="$HOME/docker-services"

if [ ! -f "$DOCKER_DIR/docker-compose.yml" ]; then
    log_info "Creating Docker services config..."
    mkdir -p "$DOCKER_DIR"
    cat > "$DOCKER_DIR/docker-compose.yml" << 'EOF'
services:
  postgres:
    image: postgres:16-alpine
    container_name: dev_postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: rails
      POSTGRES_PASSWORD: password
      POSTGRES_DB: rails_development
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    container_name: dev_redis
    restart: unless-stopped
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data

  mailcatcher:
    image: schickling/mailcatcher
    container_name: dev_mailcatcher
    restart: unless-stopped
    ports:
      - "1025:1025"
      - "1080:1080"

volumes:
  postgres_data:
  redis_data:
EOF
    log_success "Docker config created"
else
    log_skip "Docker config exists"
    # Remove obsolete version field if present
    if grep -q "^version:" "$DOCKER_DIR/docker-compose.yml" 2>/dev/null; then
        sed -i '/^version:/d' "$DOCKER_DIR/docker-compose.yml"
        log_info "Removed obsolete 'version' field from docker-compose.yml"
    fi
fi

# Start services
if docker ps &>/dev/null; then
    cd "$DOCKER_DIR"
    RUNNING=$(docker ps --format '{{.Names}}' 2>/dev/null | grep -c '^dev_' 2>/dev/null || echo "0")
    
    if [ "$RUNNING" -ge 3 ] 2>/dev/null; then
        log_skip "Docker services running"
    else
        log_info "Starting Docker services..."
        if docker compose up -d 2>&1 | grep -v "WARN.*version"; then
            sleep 5
            log_success "Docker services started"
        else
            log_error "Docker services failed to start"
        fi
    fi
    cd "$SCRIPT_DIR"
else
    log_warning "Docker not accessible (run 'newgrp docker' or logout/login)"
fi

# ============================================================================
# TEMPLATES & DOCS
# ============================================================================

[ ! -f "$HOME/templates/database.yml.template" ] && {
    mkdir -p "$HOME/templates"
    cat > "$HOME/templates/database.yml.template" << 'EOF'
default: &default
  adapter: postgresql
  encoding: unicode
  host: localhost
  port: 5432
  username: rails
  password: password
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>

development:
  <<: *default
  database: myapp_development

test:
  <<: *default
  database: myapp_test
EOF
    log_success "Database template created"
} || log_skip "Templates exist"

[ -f "$SCRIPT_DIR/docs/TOOLS_REFERENCE.md" ] && cp "$SCRIPT_DIR/docs/TOOLS_REFERENCE.md" "$HOME/TOOLS_REFERENCE.md"
[ -f "$SCRIPT_DIR/docs/QUICK_START.md" ] && cp "$SCRIPT_DIR/docs/QUICK_START.md" "$HOME/QUICK_START.md"

# ============================================================================
# FINAL SUMMARY
# ============================================================================

echo ""
echo "=========================================="
echo "  Setup Complete!"
echo "=========================================="
echo ""

log_info "Installed Versions:"
if command -v ruby &>/dev/null; then
    RUBY_VER=$(ruby -v 2>/dev/null | cut -d' ' -f2)
    RUBY_LOC=$(which ruby 2>/dev/null)
    if [[ "$RUBY_LOC" == *".asdf"* ]]; then
        echo "  Ruby: $RUBY_VER (asdf)"
    else
        echo "  Ruby: $RUBY_VER (system - NOT asdf!)"
    fi
fi
command -v node &>/dev/null && echo "  Node: $(node -v 2>/dev/null)"
command -v npm &>/dev/null && echo "  npm: $(npm -v 2>/dev/null)"
if command -v rails &>/dev/null; then
    echo "  Rails: $(rails -v 2>/dev/null)"
else
    echo "  Rails: NOT INSTALLED"
fi
command -v docker &>/dev/null && echo "  Docker: $(docker -v 2>/dev/null | cut -d' ' -f3 | tr -d ',')"
echo ""

if docker ps &>/dev/null 2>&1; then
    echo "Docker Services:"
    docker ps --format "  {{.Names}}: {{.Status}}" --filter "name=dev_" 2>/dev/null || echo "  (none running)"
    echo ""
fi

# Error Summary
if [ ${#ERRORS[@]} -gt 0 ]; then
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${RED}ERRORS (${#ERRORS[@]}):${NC}"
    for err in "${ERRORS[@]}"; do
        echo -e "  ${RED}✗${NC} $err"
    done
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
fi

if [ ${#WARNINGS[@]} -gt 0 ]; then
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}WARNINGS (${#WARNINGS[@]}):${NC}"
    for warn in "${WARNINGS[@]}"; do
        echo -e "  ${YELLOW}⚠${NC} $warn"
    done
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
fi

echo -e "${GREEN}SUCCESSES: ${#SUCCESSES[@]}${NC}"
echo ""

log_info "Next Steps:"
echo "  1. Logout and login (or run: newgrp docker && exec zsh)"
echo "  2. Verify: ruby -v && node -v && rails -v"
echo "  3. Read: cat ~/QUICK_START.md"
echo ""

[ ${#ERRORS[@]} -eq 0 ] && log_success "All tasks completed successfully!" || log_warning "Setup complete with ${#ERRORS[@]} error(s)"
echo ""
