#!/bin/bash
set -e

# Setup dotfiles

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && cd .. && pwd )"
DOTFILES_DIR="$SCRIPT_DIR/dotfiles"

# Backup existing dotfiles
backup_if_exists() {
    if [ -f "$1" ]; then
        echo "Backing up existing $1 to $1.backup"
        cp "$1" "$1.backup"
    fi
}

# Backup existing files
backup_if_exists ~/.zshrc
backup_if_exists ~/.tmux.conf
backup_if_exists ~/.gitconfig
backup_if_exists ~/.vimrc

# Copy dotfiles
if [ -f "$DOTFILES_DIR/.zshrc" ]; then
    cp "$DOTFILES_DIR/.zshrc" ~/.zshrc
    echo "Installed .zshrc"
fi

if [ -f "$DOTFILES_DIR/.tmux.conf" ]; then
    cp "$DOTFILES_DIR/.tmux.conf" ~/.tmux.conf
    echo "Installed .tmux.conf"
fi

if [ -f "$DOTFILES_DIR/.gitconfig" ]; then
    cp "$DOTFILES_DIR/.gitconfig" ~/.gitconfig
    echo "Installed .gitconfig"
    echo "NOTE: Update ~/.gitconfig with your name and email!"
fi

if [ -f "$DOTFILES_DIR/.vimrc" ]; then
    cp "$DOTFILES_DIR/.vimrc" ~/.vimrc
    echo "Installed .vimrc"
fi

if [ -f "$DOTFILES_DIR/starship.toml" ]; then
    mkdir -p ~/.config
    cp "$DOTFILES_DIR/starship.toml" ~/.config/starship.toml
    echo "Installed starship.toml"
fi

# Create tmuxinator directory
mkdir -p ~/.config/tmuxinator

if [ -f "$DOTFILES_DIR/rails.yml" ]; then
    cp "$DOTFILES_DIR/rails.yml" ~/.config/tmuxinator/rails.yml
    echo "Installed tmuxinator Rails template"
fi

echo "Dotfiles installed successfully!"
