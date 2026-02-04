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
        echo -e "${RED}✗${NC} $1 service not running"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

check_shell_config() {
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if grep -q "$2" "$1" 2>/dev/null; then
        echo -e "${GREEN}✓${NC} $3 configured in $(basename $1)"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${RED}✗${NC} $3 not configured in $(basename $1)"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
}

echo "Checking System Packages..."
echo "----------------------------"
check_command "git" "--version"
check_command "curl" "--version"
check_command "wget" "--version"
check_command "vim" "--version"
check_command "gcc" "--version"
echo ""

echo "Checking Shell..."
echo "----------------------------"
check_command "zsh" "--version"
check_directory "$HOME/.oh-my-zsh" "Oh My Zsh"
check_directory "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions" "zsh-autosuggestions"
check_directory "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting" "zsh-syntax-highlighting"
echo ""

echo "Checking asdf Version Manager..."
echo "----------------------------"
check_directory "$HOME/.asdf" "asdf"
check_shell_config "$HOME/.zshrc" "asdf.sh" "asdf"
check_shell_config "$HOME/.zshrc" "ASDF_DIR" "asdf environment"

if [ -f "$HOME/.asdf/asdf.sh" ]; then
    source "$HOME/.asdf/asdf.sh"
    check_command "asdf" "version"

    # Check for asdf plugins
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if asdf plugin list 2>/dev/null | grep -q "ruby"; then
        echo -e "${GREEN}✓${NC} asdf ruby plugin installed"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${RED}✗${NC} asdf ruby plugin not found"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi

    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if asdf plugin list 2>/dev/null | grep -q "nodejs"; then
        echo -e "${GREEN}✓${NC} asdf nodejs plugin installed"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${RED}✗${NC} asdf nodejs plugin not found"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
fi
echo ""

echo "Checking CLI Tools..."
echo "----------------------------"
check_command "eza" "--version"
check_command "btop" "--version"
check_command "lazygit" "--version"
check_command "zoxide" "--version"
check_command "starship" "--version"
check_shell_config "$HOME/.zshrc" "zoxide init" "zoxide"
check_shell_config "$HOME/.zshrc" "starship init" "starship"
echo ""

echo "Checking Docker..."
echo "----------------------------"
check_command "docker" "--version"
check_service "docker"

TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if groups | grep -q docker; then
    echo -e "${GREEN}✓${NC} User in docker group"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo -e "${RED}✗${NC} User not in docker group"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi
echo ""

echo "Checking Security & Performance..."
echo "----------------------------"
TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if sudo ufw status 2>/dev/null | grep -q "Status: active"; then
    echo -e "${GREEN}✓${NC} Firewall enabled"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo -e "${YELLOW}!${NC} Firewall not active"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
if [ -f /etc/sysctl.d/99-rails-performance.conf ]; then
    echo -e "${GREEN}✓${NC} Performance tuning applied"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
else
    echo -e "${RED}✗${NC} Performance tuning not found"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
fi

check_shell_config "$HOME/.ruby_env" "RUBY_GC" "Ruby GC optimization"
check_shell_config "$HOME/.zshrc" ".ruby_env" "Ruby GC sourced"
echo ""

echo "Checking Installed Runtimes..."
echo "----------------------------"
if [ -f "$HOME/.asdf/asdf.sh" ]; then
    source "$HOME/.asdf/asdf.sh"

    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if command -v ruby &> /dev/null; then
        echo -e "${GREEN}✓${NC} Ruby installed: $(ruby -v 2>&1 | awk '{print $2}')"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${YELLOW}!${NC} Ruby not yet installed (run: asdf install ruby latest)"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi

    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if command -v node &> /dev/null; then
        echo -e "${GREEN}✓${NC} Node.js installed: $(node -v 2>&1)"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${YELLOW}!${NC} Node.js not yet installed (run: asdf install nodejs latest)"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi

    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
    if command -v rails &> /dev/null; then
        echo -e "${GREEN}✓${NC} Rails installed: $(rails -v 2>&1)"
        PASSED_CHECKS=$((PASSED_CHECKS + 1))
    else
        echo -e "${YELLOW}!${NC} Rails not yet installed (run: gem install rails)"
        FAILED_CHECKS=$((FAILED_CHECKS + 1))
    fi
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
    echo "Your Rails development environment is ready!"
    echo ""
    echo "Start developing:"
    echo "  $ rails new myapp"
    echo "  $ cd myapp && bin/dev"
    exit 0
elif [ $FAILED_CHECKS -le 3 ]; then
    echo -e "${YELLOW}⚠ Some checks failed, but installation is mostly complete${NC}"
    echo "Review failed items above."
    echo ""
    echo "If Ruby/Node/Rails are not installed yet:"
    echo "  $ source ~/.zshrc"
    echo "  $ asdf install ruby latest"
    echo "  $ asdf install nodejs latest"
    echo "  $ asdf global ruby <version>"
    echo "  $ asdf global nodejs <version>"
    echo "  $ gem install rails"
    exit 0
else
    echo -e "${RED}✗ Multiple checks failed. Please review the installation.${NC}"
    echo "Try running setup.sh again or check the output above."
    exit 1
fi
