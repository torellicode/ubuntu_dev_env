#!/bin/bash
set -e

# Rails Development Environment Setup Script
# Idempotent - Safe to run multiple times
# Automated setup for Ubuntu Server LTS

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_skip() {
    echo -e "${CYAN}[SKIP]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
    log_error "Please do not run this script as root. Run as your regular user."
    exit 1
fi

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Version configuration
RUBY_VERSION="3.3.6"
NODEJS_VERSION="22.12.0"

echo ""
echo "=========================================="
echo "  Rails Development Environment Setup"
echo "=========================================="
echo ""
log_info "Target versions: Ruby ${RUBY_VERSION}, Node.js ${NODEJS_VERSION}"
log_info "This script is idempotent - safe to run multiple times"
echo ""

# ============================================================================
# SYSTEM UPDATES
# ============================================================================

log_info "Checking system updates..."
sudo apt update -qq

# Only upgrade if there are packages to upgrade
UPGRADABLE=$(apt list --upgradable 2>/dev/null | grep -c upgradable || true)
if [ "$UPGRADABLE" -gt 1 ]; then
    log_info "Upgrading ${UPGRADABLE} packages..."
    sudo apt upgrade -y
    log_success "System upgraded"
else
    log_skip "System already up to date"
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
    if ! dpkg -l | grep -q "^ii  $package "; then
        MISSING_PACKAGES+=("$package")
    fi
done

if [ ${#MISSING_PACKAGES[@]} -gt 0 ]; then
    log_info "Installing ${#MISSING_PACKAGES[@]} missing packages..."
    sudo apt install -y "${MISSING_PACKAGES[@]}"
    log_success "Essential packages installed"
else
    log_skip "All essential packages already installed"
fi

# ============================================================================
# QEMU GUEST AGENT (Proxmox)
# ============================================================================

if ! dpkg -l | grep -q "^ii  qemu-guest-agent "; then
    log_info "Installing qemu-guest-agent..."
    sudo apt install -y qemu-guest-agent
    sudo systemctl enable qemu-guest-agent 2>/dev/null || true
    sudo systemctl start qemu-guest-agent 2>/dev/null || true
    log_success "Qemu-guest-agent installed"
else
    if systemctl is-active --quiet qemu-guest-agent; then
        log_skip "Qemu-guest-agent already running"
    else
        sudo systemctl start qemu-guest-agent 2>/dev/null || true
        log_success "Qemu-guest-agent started"
    fi
fi

# ============================================================================
# SWAP CONFIGURATION
# ============================================================================

if swapon --show | grep -q .; then
    log_info "Disabling swap (32GB RAM optimization)..."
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
    log_skip "Docker already installed: $(docker --version)"
else
    log_info "Installing Docker..."
    
    # Add Docker's GPG key
    sudo mkdir -p /etc/apt/keyrings
    if [ ! -f /etc/apt/keyrings/docker.gpg ]; then
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    fi
    
    # Add Docker repository
    if [ ! -f /etc/apt/sources.list.d/docker.list ]; then
        echo \
          "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
          $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    fi
    
    # Install Docker
    sudo apt update -qq
    sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    
    log_success "Docker installed: $(docker --version)"
fi

# Add user to docker group if not already
if ! groups $USER | grep -q docker; then
    log_info "Adding $USER to docker group..."
    sudo usermod -aG docker $USER
    log_success "Added to docker group (requires re-login to take effect)"
else
    log_skip "User already in docker group"
fi

# Enable Docker service
if ! systemctl is-active --quiet docker; then
    sudo systemctl enable docker
    sudo systemctl start docker
    log_success "Docker service started"
else
    log_skip "Docker service already running"
fi

# ============================================================================
# ASDF VERSION MANAGER
# ============================================================================

if [ -d "$HOME/.asdf" ]; then
    log_skip "asdf already installed"
    # Update asdf to latest version
    cd "$HOME/.asdf"
    git fetch --tags -q
    LATEST_TAG=$(git describe --tags `git rev-list --tags --max-count=1`)
    CURRENT_TAG=$(git describe --tags 2>/dev/null || echo "unknown")
    
    if [ "$LATEST_TAG" != "$CURRENT_TAG" ]; then
        log_info "Updating asdf from $CURRENT_TAG to $LATEST_TAG..."
        git checkout $LATEST_TAG -q
        log_success "asdf updated to $LATEST_TAG"
    else
        log_skip "asdf already at latest version: $CURRENT_TAG"
    fi
    cd "$SCRIPT_DIR"
else
    log_info "Installing asdf..."
    git clone https://github.com/asdf-vm/asdf.git "$HOME/.asdf" --branch v0.14.1 -q
    log_success "asdf installed"
fi

# Source asdf for current session
if [ -f "$HOME/.asdf/asdf.sh" ]; then
    source "$HOME/.asdf/asdf.sh"
fi

# Add asdf to bashrc if not present
if ! grep -q "/.asdf/asdf.sh" "$HOME/.bashrc" 2>/dev/null; then
    echo "" >> "$HOME/.bashrc"
    echo "# asdf version manager" >> "$HOME/.bashrc"
    echo ". \$HOME/.asdf/asdf.sh" >> "$HOME/.bashrc"
    echo ". \$HOME/.asdf/completions/asdf.bash" >> "$HOME/.bashrc"
    log_success "asdf added to .bashrc"
else
    log_skip "asdf already in .bashrc"
fi

# Add asdf plugins
for plugin in ruby nodejs postgres redis; do
    if ! asdf plugin list | grep -q "^${plugin}$"; then
        log_info "Adding asdf plugin: $plugin..."
        asdf plugin add $plugin 2>/dev/null || true
        log_success "Plugin added: $plugin"
    else
        log_skip "asdf plugin already exists: $plugin"
    fi
done

# ============================================================================
# MODERN CLI TOOLS
# ============================================================================

# Install eza (modern ls)
if command -v eza &> /dev/null; then
    log_skip "eza already installed"
else
    log_info "Installing eza..."
    sudo mkdir -p /etc/apt/keyrings
    wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | sudo gpg --dearmor -o /etc/apt/keyrings/gierens.gpg 2>/dev/null || true
    echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | sudo tee /etc/apt/sources.list.d/gierens.list > /dev/null
    sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list 2>/dev/null || true
    sudo apt update -qq
    sudo apt install -y eza
    log_success "eza installed"
fi

# Install btop
if command -v btop &> /dev/null; then
    log_skip "btop already installed"
else
    log_info "Installing btop..."
    sudo apt install -y btop
    log_success "btop installed"
fi

# Install lazygit
if command -v lazygit &> /dev/null; then
    log_skip "lazygit already installed"
else
    log_info "Installing lazygit..."
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*')
    curl -Lo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz" 2>/dev/null
    tar xf /tmp/lazygit.tar.gz -C /tmp lazygit
    sudo install /tmp/lazygit /usr/local/bin
    rm /tmp/lazygit /tmp/lazygit.tar.gz
    log_success "lazygit installed"
fi

# Install zoxide
if command -v zoxide &> /dev/null; then
    log_skip "zoxide already installed"
else
    log_info "Installing zoxide..."
    curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash
    log_success "zoxide installed"
fi

# Install starship
if command -v starship &> /dev/null; then
    log_skip "starship already installed"
else
    log_info "Installing starship..."
    curl -sS https://starship.rs/install.sh | sh -s -- -y
    log_success "starship installed"
fi

# Install GitHub CLI
if command -v gh &> /dev/null; then
    log_skip "GitHub CLI already installed"
else
    log_info "Installing GitHub CLI..."
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg 2>/dev/null
    sudo chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
    sudo apt update -qq
    sudo apt install -y gh
    log_success "GitHub CLI installed"
fi

# Install tmuxinator
if command -v tmuxinator &> /dev/null; then
    log_skip "tmuxinator already installed"
else
    log_info "Installing tmuxinator..."
    sudo apt install -y ruby-full
    sudo gem install tmuxinator
    log_success "tmuxinator installed"
fi

# ============================================================================
# ZSH AND OH MY ZSH
# ============================================================================

# Install Oh My Zsh
if [ -d "$HOME/.oh-my-zsh" ]; then
    log_skip "Oh My Zsh already installed"
else
    log_info "Installing Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    log_success "Oh My Zsh installed"
fi

# Install zsh plugins
if [ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions" ]; then
    log_info "Installing zsh-autosuggestions..."
    git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions -q
    log_success "zsh-autosuggestions installed"
else
    log_skip "zsh-autosuggestions already installed"
fi

if [ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting" ]; then
    log_info "Installing zsh-syntax-highlighting..."
    git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting -q
    log_success "zsh-syntax-highlighting installed"
else
    log_skip "zsh-syntax-highlighting already installed"
fi

# Change default shell to zsh
if [ "$SHELL" != "$(which zsh)" ]; then
    log_info "Changing default shell to zsh..."
    chsh -s $(which zsh)
    log_success "Default shell changed to zsh (takes effect on next login)"
else
    log_skip "Default shell already zsh"
fi

# ============================================================================
# DOTFILES
# ============================================================================

log_info "Installing dotfiles..."

# Backup and install .zshrc
if [ -f "$SCRIPT_DIR/dotfiles/.zshrc" ]; then
    if [ -f "$HOME/.zshrc" ] && ! cmp -s "$SCRIPT_DIR/dotfiles/.zshrc" "$HOME/.zshrc"; then
        cp "$HOME/.zshrc" "$HOME/.zshrc.backup.$(date +%Y%m%d_%H%M%S)"
        log_info "Backed up existing .zshrc"
    fi
    cp "$SCRIPT_DIR/dotfiles/.zshrc" "$HOME/.zshrc"
    log_success "Installed .zshrc"
else
    log_warning "dotfiles/.zshrc not found"
fi

# Backup and install .tmux.conf
if [ -f "$SCRIPT_DIR/dotfiles/.tmux.conf" ]; then
    if [ -f "$HOME/.tmux.conf" ] && ! cmp -s "$SCRIPT_DIR/dotfiles/.tmux.conf" "$HOME/.tmux.conf"; then
        cp "$HOME/.tmux.conf" "$HOME/.tmux.conf.backup.$(date +%Y%m%d_%H%M%S)"
        log_info "Backed up existing .tmux.conf"
    fi
    cp "$SCRIPT_DIR/dotfiles/.tmux.conf" "$HOME/.tmux.conf"
    log_success "Installed .tmux.conf"
else
    log_warning "dotfiles/.tmux.conf not found"
fi

# Backup and install .gitconfig
if [ -f "$SCRIPT_DIR/dotfiles/.gitconfig" ]; then
    if [ -f "$HOME/.gitconfig" ] && ! cmp -s "$SCRIPT_DIR/dotfiles/.gitconfig" "$HOME/.gitconfig"; then
        cp "$HOME/.gitconfig" "$HOME/.gitconfig.backup.$(date +%Y%m%d_%H%M%S)"
        log_info "Backed up existing .gitconfig"
    fi
    cp "$SCRIPT_DIR/dotfiles/.gitconfig" "$HOME/.gitconfig"
    log_warning "Don't forget to update ~/.gitconfig with your name and email!"
else
    log_warning "dotfiles/.gitconfig not found"
fi

# Backup and install .vimrc
if [ -f "$SCRIPT_DIR/dotfiles/.vimrc" ]; then
    if [ -f "$HOME/.vimrc" ] && ! cmp -s "$SCRIPT_DIR/dotfiles/.vimrc" "$HOME/.vimrc"; then
        cp "$HOME/.vimrc" "$HOME/.vimrc.backup.$(date +%Y%m%d_%H%M%S)"
        log_info "Backed up existing .vimrc"
    fi
    cp "$SCRIPT_DIR/dotfiles/.vimrc" "$HOME/.vimrc"
    log_success "Installed .vimrc"
else
    log_warning "dotfiles/.vimrc not found"
fi

# Install starship config
if [ -f "$SCRIPT_DIR/dotfiles/starship.toml" ]; then
    mkdir -p "$HOME/.config"
    cp "$SCRIPT_DIR/dotfiles/starship.toml" "$HOME/.config/starship.toml"
    log_success "Installed starship.toml"
else
    log_warning "dotfiles/starship.toml not found"
fi

# Install tmuxinator config
if [ -f "$SCRIPT_DIR/dotfiles/rails.yml" ]; then
    mkdir -p "$HOME/.config/tmuxinator"
    cp "$SCRIPT_DIR/dotfiles/rails.yml" "$HOME/.config/tmuxinator/rails.yml"
    log_success "Installed tmuxinator Rails template"
else
    log_warning "dotfiles/rails.yml not found"
fi

# ============================================================================
# RUBY INSTALLATION
# ============================================================================

# Check if Ruby version is already installed
if asdf list ruby 2>/dev/null | grep -q "$RUBY_VERSION"; then
    log_skip "Ruby $RUBY_VERSION already installed"
    # Set as global if not already
    if ! asdf current ruby 2>/dev/null | grep -q "$RUBY_VERSION"; then
        asdf global ruby $RUBY_VERSION
        log_success "Set Ruby $RUBY_VERSION as global"
    fi
else
    log_info "Installing Ruby $RUBY_VERSION (this takes 5-10 minutes)..."
    asdf install ruby $RUBY_VERSION
    asdf global ruby $RUBY_VERSION
    log_success "Ruby $RUBY_VERSION installed"
fi

# ============================================================================
# NODE.JS INSTALLATION
# ============================================================================

# Check if Node.js version is already installed
if asdf list nodejs 2>/dev/null | grep -q "$NODEJS_VERSION"; then
    log_skip "Node.js $NODEJS_VERSION already installed"
    # Set as global if not already
    if ! asdf current nodejs 2>/dev/null | grep -q "$NODEJS_VERSION"; then
        asdf global nodejs $NODEJS_VERSION
        log_success "Set Node.js $NODEJS_VERSION as global"
    fi
else
    log_info "Installing Node.js $NODEJS_VERSION..."
    asdf install nodejs $NODEJS_VERSION
    asdf global nodejs $NODEJS_VERSION
    log_success "Node.js $NODEJS_VERSION installed"
fi

# Reshim to ensure binaries are in PATH
asdf reshim ruby 2>/dev/null || true
asdf reshim nodejs 2>/dev/null || true

# ============================================================================
# RAILS AND BUNDLER
# ============================================================================

# Install Bundler if not present
if ! gem list bundler -i &>/dev/null; then
    log_info "Installing Bundler..."
    gem install bundler --no-document
    asdf reshim ruby
    log_success "Bundler installed"
else
    log_skip "Bundler already installed"
fi

# Install Rails if not present
if ! gem list rails -i &>/dev/null; then
    log_info "Installing Rails (latest stable)..."
    gem install rails --no-document
    asdf reshim ruby
    log_success "Rails installed: $(rails --version)"
else
    log_skip "Rails already installed: $(rails --version)"
fi

# ============================================================================
# DOCKER SERVICES SETUP
# ============================================================================

DOCKER_SERVICES_DIR="$HOME/docker-services"

if [ ! -f "$DOCKER_SERVICES_DIR/docker-compose.yml" ]; then
    log_info "Setting up Docker Compose for development services..."
    mkdir -p "$DOCKER_SERVICES_DIR"

    cat > "$DOCKER_SERVICES_DIR/docker-compose.yml" << 'EOF'
version: '3.8'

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
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U rails"]
      interval: 10s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    container_name: dev_redis
    restart: unless-stopped
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5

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
    log_success "Docker Compose configuration created"
else
    log_skip "Docker Compose configuration already exists"
fi

# Start Docker services if not running
if command -v docker &> /dev/null; then
    cd "$DOCKER_SERVICES_DIR"
    
    # Check if containers exist and are running
    CONTAINERS_RUNNING=true
    for container in dev_postgres dev_redis dev_mailcatcher; do
        if ! docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
            CONTAINERS_RUNNING=false
            break
        fi
    done
    
    if [ "$CONTAINERS_RUNNING" = true ]; then
        log_skip "Docker services already running"
    else
        log_info "Starting Docker services..."
        docker compose up -d
        sleep 10  # Wait for services to initialize
        log_success "Docker services started"
    fi
    
    cd "$SCRIPT_DIR"
fi

# ============================================================================
# TEMPLATES AND DOCUMENTATION
# ============================================================================

# Create database.yml template
if [ ! -f "$HOME/templates/database.yml.template" ]; then
    log_info "Creating Rails templates..."
    mkdir -p "$HOME/templates"
    
    cat > "$HOME/templates/database.yml.template" << 'EOF'
# PostgreSQL configuration for Docker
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
  database: <%= ENV.fetch("DATABASE_NAME", "myapp") %>_development

test:
  <<: *default
  database: <%= ENV.fetch("DATABASE_NAME", "myapp") %>_test

production:
  <<: *default
  database: <%= ENV.fetch("DATABASE_NAME", "myapp") %>_production
  username: <%= ENV['DATABASE_USERNAME'] %>
  password: <%= ENV['DATABASE_PASSWORD'] %>
EOF
    log_success "Database template created"
else
    log_skip "Templates already exist"
fi

# Copy documentation
if [ -f "$SCRIPT_DIR/docs/TOOLS_REFERENCE.md" ]; then
    cp "$SCRIPT_DIR/docs/TOOLS_REFERENCE.md" "$HOME/TOOLS_REFERENCE.md"
    log_success "Tools reference installed at ~/TOOLS_REFERENCE.md"
fi

if [ -f "$SCRIPT_DIR/docs/QUICK_START.md" ]; then
    cp "$SCRIPT_DIR/docs/QUICK_START.md" "$HOME/QUICK_START.md"
    log_success "Quick start guide installed at ~/QUICK_START.md"
fi

# ============================================================================
# FINAL SUMMARY
# ============================================================================

echo ""
echo "=========================================="
log_success "Setup Complete!"
echo "=========================================="
echo ""

log_info "Installed Versions:"
if command -v ruby &> /dev/null; then
    echo "  Ruby: $(ruby -v | cut -d' ' -f2)"
fi
if command -v node &> /dev/null; then
    echo "  Node.js: $(node -v)"
fi
if command -v rails &> /dev/null; then
    echo "  Rails: $(rails -v)"
fi
if command -v docker &> /dev/null; then
    echo "  Docker: $(docker -v | cut -d' ' -f3 | tr -d ',')"
fi
echo ""

if command -v docker &> /dev/null && docker ps &>/dev/null; then
    log_info "Docker Services:"
    docker ps --format "  {{.Names}}: {{.Status}}" --filter "name=dev_"
    echo ""
    log_info "Service Connection Details:"
    echo "  PostgreSQL: localhost:5432 (user: rails, pass: password)"
    echo "  Redis: localhost:6379"
    echo "  Mailcatcher: http://192.168.1.220:1080"
    echo ""
fi

log_info "Next Steps:"
echo "  1. Restart shell: exec zsh"
echo "  2. Read guide: cat ~/QUICK_START.md"
echo "  3. Create project: rails new myapp --database=postgresql"
echo "  4. Use template: cp ~/templates/database.yml.template myapp/config/database.yml"
echo ""

log_info "Manage Services:"
echo "  cd ~/docker-services"
echo "  docker compose stop|start|restart"
echo ""

log_warning "IMPORTANT: Run 'exec zsh' to activate all changes"
echo ""
