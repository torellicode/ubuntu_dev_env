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

log_info "Starting Rails Development Environment Setup..."
log_info "This will take 10-20 minutes depending on your internet connection."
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

# Enable and start qemu-guest-agent
log_info "Configuring qemu-guest-agent..."
sudo systemctl enable qemu-guest-agent
sudo systemctl start qemu-guest-agent
log_success "Qemu-guest-agent configured"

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

# Final message
echo ""
echo "=========================================="
log_success "Setup Complete!"
echo "=========================================="
echo ""
log_info "Next steps:"
echo "  1. Log out and log back in (or run: exec zsh)"
echo "  2. Read the documentation: cat ~/QUICK_START.md"
echo "  3. Install Ruby: asdf install ruby 3.3.0"
echo "  4. Install Node: asdf install nodejs 20.11.1"
echo "  5. Set global versions: asdf global ruby 3.3.0 && asdf global nodejs 20.11.1"
echo ""
log_info "Full tool reference available at: ~/TOOLS_REFERENCE.md"
echo ""
log_warning "IMPORTANT: Restart your shell or run 'exec zsh' to apply all changes"
echo ""
