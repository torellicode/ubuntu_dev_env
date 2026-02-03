#!/bin/bash
set -e

# Rails Development Environment Setup Script
# Automated setup for Ubuntu Server LTS
# Designed for SSH-based development with RubyMine Remote Development

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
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
POSTGRES_VERSION="16.6"
REDIS_VERSION="7.4.2"

log_info "Starting Rails Development Environment Setup..."
log_info "This will take 20-30 minutes depending on your internet connection."
echo ""
log_info "Installing: Ruby ${RUBY_VERSION}, Node.js ${NODEJS_VERSION}"
echo ""

# Update system
log_info "Updating system packages..."
sudo apt update
sudo apt upgrade -y
log_success "System updated"

# Install essential packages
log_info "Installing essential build tools and dependencies..."
sudo apt install -y \
    build-essential \
    curl \
    wget \
    git \
    vim \
    zsh \
    tmux \
    htop \
    ncdu \
    ripgrep \
    fzf \
    bat \
    jq \
    tree \
    unzip \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    libssl-dev \
    libreadline-dev \
    zlib1g-dev \
    autoconf \
    bison \
    libyaml-dev \
    libncurses5-dev \
    libffi-dev \
    libgdbm-dev \
    libpq-dev \
    libsqlite3-dev \
    libxml2-dev \
    libxslt1-dev \
    libcurl4-openssl-dev \
    libxext6 \
    libxrender1 \
    libxtst6 \
    libxi6 \
    libfreetype6 \
    qemu-guest-agent

log_success "Essential packages installed"

# Enable and start qemu-guest-agent (ignore errors if not on Proxmox)
log_info "Configuring qemu-guest-agent..."
sudo systemctl enable qemu-guest-agent 2>/dev/null || true
sudo systemctl start qemu-guest-agent 2>/dev/null || true
log_success "Qemu-guest-agent configured (or skipped if not needed)"

# Disable swap (32GB RAM is plenty)
log_info "Disabling swap (you have 32GB RAM)..."
sudo swapoff -a
sudo sed -i '/swap/d' /etc/fstab
log_success "Swap disabled"

# Run subscripts
log_info "Running installation scripts..."

# Install Docker
if [ -f "$SCRIPT_DIR/scripts/install-docker.sh" ]; then
    log_info "Installing Docker..."
    bash "$SCRIPT_DIR/scripts/install-docker.sh"
    log_success "Docker installed"
else
    log_warning "Docker installation script not found, skipping..."
fi

# Install asdf
if [ -f "$SCRIPT_DIR/scripts/install-asdf.sh" ]; then
    log_info "Installing asdf version manager..."
    bash "$SCRIPT_DIR/scripts/install-asdf.sh"
    log_success "asdf installed"
else
    log_warning "asdf installation script not found, skipping..."
fi

# Source asdf for this session
if [ -f "$HOME/.asdf/asdf.sh" ]; then
    source "$HOME/.asdf/asdf.sh"
fi

# Install development tools
if [ -f "$SCRIPT_DIR/scripts/install-dev-tools.sh" ]; then
    log_info "Installing development tools..."
    bash "$SCRIPT_DIR/scripts/install-dev-tools.sh"
    log_success "Development tools installed"
else
    log_warning "Development tools installation script not found, skipping..."
fi

# Setup dotfiles
if [ -f "$SCRIPT_DIR/scripts/setup-dotfiles.sh" ]; then
    log_info "Setting up dotfiles..."
    bash "$SCRIPT_DIR/scripts/setup-dotfiles.sh"
    log_success "Dotfiles configured"
else
    log_warning "Dotfiles setup script not found, skipping..."
fi

# Setup shell (zsh)
if [ -f "$SCRIPT_DIR/scripts/setup-shell.sh" ]; then
    log_info "Configuring shell..."
    bash "$SCRIPT_DIR/scripts/setup-shell.sh"
    log_success "Shell configured"
else
    log_warning "Shell setup script not found, skipping..."
fi

# Install Ruby
log_info "Installing Ruby ${RUBY_VERSION} (this takes 5-10 minutes)..."
if command -v asdf &> /dev/null; then
    asdf install ruby ${RUBY_VERSION}
    asdf global ruby ${RUBY_VERSION}
    log_success "Ruby ${RUBY_VERSION} installed"
else
    log_error "asdf not found. Cannot install Ruby."
fi

# Install Node.js
log_info "Installing Node.js ${NODEJS_VERSION}..."
if command -v asdf &> /dev/null; then
    asdf install nodejs ${NODEJS_VERSION}
    asdf global nodejs ${NODEJS_VERSION}
    log_success "Node.js ${NODEJS_VERSION} installed"
else
    log_error "asdf not found. Cannot install Node.js."
fi

# Reshim to ensure gem binaries are in PATH
if command -v asdf &> /dev/null; then
    asdf reshim ruby
    asdf reshim nodejs
fi

# Install Rails
log_info "Installing Rails (latest stable)..."
if command -v gem &> /dev/null; then
    gem install rails --no-document
    asdf reshim ruby
    RAILS_VERSION=$(rails --version)
    log_success "Rails installed: ${RAILS_VERSION}"
else
    log_error "gem command not found. Cannot install Rails."
fi

# Install Bundler
log_info "Installing Bundler..."
if command -v gem &> /dev/null; then
    gem install bundler --no-document
    asdf reshim ruby
    log_success "Bundler installed"
fi

# Setup Docker Compose for development services
log_info "Setting up Docker Compose for development services..."
mkdir -p "$HOME/docker-services"

cat > "$HOME/docker-services/docker-compose.yml" << 'EOF'
version: '3.8'

services:
  # PostgreSQL Database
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

  # Redis Cache & Sidekiq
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

  # Mailcatcher (for development email testing)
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

log_success "Docker Compose configuration created at ~/docker-services/"

# Start Docker services
if command -v docker &> /dev/null; then
    log_info "Starting Docker services (PostgreSQL, Redis, Mailcatcher)..."
    cd "$HOME/docker-services"
    docker compose up -d
    
    # Wait for services to be healthy
    log_info "Waiting for services to start (15 seconds)..."
    sleep 15
    
    log_success "Docker services started!"
    echo ""
    log_info "Service details:"
    echo "  PostgreSQL: localhost:5432"
    echo "    - User: rails"
    echo "    - Password: password"
    echo "    - Database: rails_development"
    echo ""
    echo "  Redis: localhost:6379"
    echo ""
    echo "  Mailcatcher:"
    echo "    - SMTP: localhost:1025"
    echo "    - Web UI: http://192.168.1.220:1080"
    echo ""
    
    cd "$SCRIPT_DIR"
else
    log_warning "Docker not found. Skipping service startup."
fi

# Copy documentation to home directory
log_info "Installing documentation..."
if [ -f "$SCRIPT_DIR/docs/TOOLS_REFERENCE.md" ]; then
    cp "$SCRIPT_DIR/docs/TOOLS_REFERENCE.md" "$HOME/TOOLS_REFERENCE.md"
    log_success "Documentation installed at ~/TOOLS_REFERENCE.md"
fi

if [ -f "$SCRIPT_DIR/docs/QUICK_START.md" ]; then
    cp "$SCRIPT_DIR/docs/QUICK_START.md" "$HOME/QUICK_START.md"
    log_success "Quick start guide installed at ~/QUICK_START.md"
fi

# Create database.yml template
log_info "Creating Rails database.yml template..."
mkdir -p "$HOME/templates"
cat > "$HOME/templates/database.yml.template" << 'EOF'
# PostgreSQL configuration for Docker
# Copy this to your Rails project: config/database.yml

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

log_success "Database template created at ~/templates/database.yml.template"

# Final message
echo ""
echo "=========================================="
log_success "Setup Complete!"
echo "=========================================="
echo ""
log_info "Installed versions:"
if command -v ruby &> /dev/null; then
    echo "  Ruby: $(ruby -v)"
fi
if command -v node &> /dev/null; then
    echo "  Node.js: $(node -v)"
fi
if command -v rails &> /dev/null; then
    echo "  Rails: $(rails -v)"
fi
if command -v docker &> /dev/null; then
    echo "  Docker: $(docker -v)"
fi
echo ""

log_info "Docker services running:"
if command -v docker &> /dev/null; then
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
fi
echo ""

log_info "Next steps:"
echo "  1. Restart your shell: exec zsh"
echo "  2. Read quick start: cat ~/QUICK_START.md"
echo "  3. Create Rails project: rails new myapp --database=postgresql"
echo "  4. Use database template: cp ~/templates/database.yml.template myapp/config/database.yml"
echo "  5. Create database: cd myapp && rails db:create"
echo ""
log_info "Manage Docker services:"
echo "  cd ~/docker-services"
echo "  docker compose stop     # Stop services"
echo "  docker compose start    # Start services"
echo "  docker compose restart  # Restart services"
echo "  docker compose down     # Stop and remove"
echo ""
log_warning "IMPORTANT: Restart your shell or run 'exec zsh' to apply all changes"
echo ""
