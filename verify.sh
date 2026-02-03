#!/bin/bash

# Installation Verification Script
# Run this after setup.sh to verify everything is installed correctly

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "=================================================="
echo "  Rails Development Environment - Verification"
echo "=================================================="
echo ""

TOTAL_CHECKS=0
PASSED_CHECKS=0
FAILED_CHECKS=0

check_command() {
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if command -v $1 &> /dev/null; then
        echo -e "${GREEN}✓${NC} $1 installed"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
        if [ ! -z "$2" ]; then
            VERSION=$($1 $2 2>&1 | head -n1)
            echo "  └─ $VERSION"
        fi
    else
        echo -e "${RED}✗${NC} $1 not found"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

check_file() {
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if [ -f "$1" ]; then
        echo -e "${GREEN}✓${NC} $2 exists"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${RED}✗${NC} $2 not found"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

check_directory() {
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if [ -d "$1" ]; then
        echo -e "${GREEN}✓${NC} $2 exists"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${RED}✗${NC} $2 not found"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

check_service() {
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if systemctl is-active --quiet $1; then
        echo -e "${GREEN}✓${NC} $1 service running"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${YELLOW}!${NC} $1 service not running"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

echo "Checking System Packages..."
echo "----------------------------"
check_command "git" "--version"
check_command "curl" "--version"
check_command "wget" "--version"
check_command "vim" "--version"
echo ""

echo "Checking Shell & Terminal..."
echo "----------------------------"
check_command "zsh" "--version"
check_command "tmux" "-V"
check_directory "$HOME/.oh-my-zsh" "Oh My Zsh"
check_directory "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions" "zsh-autosuggestions"
check_directory "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting" "zsh-syntax-highlighting"
echo ""

echo "Checking Version Managers..."
echo "----------------------------"
check_directory "$HOME/.asdf" "asdf"
if [ -f "$HOME/.asdf/asdf.sh" ]; then
    source "$HOME/.asdf/asdf.sh"
    check_command "asdf" "version"
fi
echo ""

echo "Checking Modern CLI Tools..."
echo "----------------------------"
check_command "eza" "--version"
check_command "batcat" "--version"
check_command "rg" "--version"
check_command "fzf" "--version"
check_command "btop" "--version"
check_command "ncdu" "--version"
check_command "lazygit" "--version"
check_command "zoxide" "--version"
check_command "starship" "--version"
check_command "gh" "--version"
check_command "tmuxinator" "version"
echo ""

echo "Checking Docker..."
echo "----------------------------"
check_command "docker" "--version"
check_command "docker" "compose version"
check_service "docker"
echo ""

echo "Checking Dotfiles..."
echo "----------------------------"
check_file "$HOME/.zshrc" ".zshrc"
check_file "$HOME/.tmux.conf" ".tmux.conf"
check_file "$HOME/.gitconfig" ".gitconfig"
check_file "$HOME/.vimrc" ".vimrc"
check_file "$HOME/.config/starship.toml" "starship.toml"
check_file "$HOME/.config/tmuxinator/rails.yml" "tmuxinator Rails template"
echo ""

echo "Checking Documentation..."
echo "----------------------------"
check_file "$HOME/QUICK_START.md" "Quick Start Guide"
check_file "$HOME/TOOLS_REFERENCE.md" "Tools Reference"
echo ""

echo "Checking System Configuration..."
echo "----------------------------"
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if ! swapon --show | grep -q .; then
    echo -e "${GREEN}✓${NC} Swap is disabled"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo -e "${YELLOW}!${NC} Swap is still enabled"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if systemctl is-active --quiet qemu-guest-agent; then
    echo -e "${GREEN}✓${NC} Qemu Guest Agent running"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo -e "${YELLOW}!${NC} Qemu Guest Agent not running (OK if not on Proxmox)"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi
echo ""

echo "=================================================="
echo "  Results"
echo "=================================================="
echo -e "Total checks: $TOTAL_CHECKS"
echo -e "${GREEN}Passed: $PASSED_CHECKS${NC}"
echo -e "${RED}Failed: $FAILED_CHECKS${NC}"
echo ""

if [ $FAILED_CHECKS -eq 0 ]; then
    echo -e "${GREEN}✓ All checks passed!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Restart your shell: exec zsh"
    echo "  2. Install Ruby: asdf install ruby 3.3.0"
    echo "  3. Install Node: asdf install nodejs 20.11.1"
    echo "  4. Read the quick start: cat ~/QUICK_START.md"
    exit 0
elif [ $FAILED_CHECKS -le 3 ]; then
    echo -e "${YELLOW}⚠ Some checks failed, but installation is mostly complete${NC}"
    echo "Review failed items above and fix if necessary."
    exit 0
else
    echo -e "${RED}✗ Multiple checks failed. Please review the installation.${NC}"
    echo "Try running setup.sh again or check the logs."
    exit 1
fi
