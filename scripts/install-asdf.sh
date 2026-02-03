#!/bin/bash
set -e

# Install asdf version manager

# Clone asdf repository
git clone https://github.com/asdf-vm/asdf.git ~/.asdf --branch v0.14.0

# Add asdf to shell configuration (will be sourced by dotfiles)
echo "" >> ~/.bashrc
echo "# asdf version manager" >> ~/.bashrc
echo ". \$HOME/.asdf/asdf.sh" >> ~/.bashrc
echo ". \$HOME/.asdf/completions/asdf.bash" >> ~/.bashrc

# Source asdf for current session
. $HOME/.asdf/asdf.sh

# Add Ruby plugin
asdf plugin add ruby https://github.com/asdf-vm/asdf-ruby.git

# Add Node.js plugin
asdf plugin add nodejs https://github.com/asdf-vm/asdf-nodejs.git

# Add Postgres plugin (useful for local testing)
asdf plugin add postgres https://github.com/smashedtoatoms/asdf-postgres.git

# Add Redis plugin
asdf plugin add redis https://github.com/smashedtoatoms/asdf-redis.git

echo "asdf installed successfully!"
echo "Available plugins: ruby, nodejs, postgres, redis"
echo ""
echo "To install a version: asdf install ruby 3.3.0"
echo "To set global version: asdf global ruby 3.3.0"
echo "To see installed versions: asdf list ruby"
