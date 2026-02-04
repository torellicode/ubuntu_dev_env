# Rails Development Environment - Automated Setup

> 🚀 **Transform a fresh Ubuntu Server into a fully-configured Rails development powerhouse in under 15 minutes.**

This repository contains a complete, production-ready automated setup for Ruby on Rails development on Ubuntu Server LTS. Designed specifically for SSH-based development with JetBrains RubyMine Remote Development support.

---

## ✨ Features

### 🛠️ Complete Development Stack
- **asdf** - Universal version manager (Ruby, Node.js, Postgres, Redis)
- **Docker & Docker Compose** - Containerized services
- **Zsh + Oh My Zsh** - Enhanced shell with plugins
- **Tmux + Tmuxinator** - Terminal multiplexing and session management
- **Modern CLI tools** - eza, bat, ripgrep, fzf, lazygit, btop, and more
- **Starship** - Fast, customizable prompt
- **Vim** - Configured for Rails development

### 🎯 Optimized for Remote Development
- Fully compatible with **JetBrains Gateway** and **RubyMine Remote Development**
- All necessary dependencies pre-installed
- 32GB RAM optimization (swap disabled)
- Qemu Guest Agent configured (for Proxmox VMs)

### 📚 Comprehensive Documentation
- **Quick Start Guide** - Get coding in 5 minutes
- **Tools Reference** - Complete command reference for all installed tools
- Both installed to `~/QUICK_START.md` and `~/TOOLS_REFERENCE.md`

### ⚡ Smart Automation
- One-command setup
- Idempotent scripts (safe to run multiple times)
- Colored output and progress indication
- Error handling and validation

---

## 🚀 Quick Start

### Prerequisites

Fresh Ubuntu Server LTS installation (22.04 or 24.04) with:
- User account with sudo privileges
- Internet connection
- Git installed

### Installation

```bash
# Install git (if not already installed)
sudo apt update -y && sudo apt upgrade -y && sudo apt install -y git

# Clone this repository
git clone https://github.com/torellicode/ubuntu-dev-env.git

# Navigate to directory
cd ubuntu-dev-env

# Make the script executable
chmod +x setup.sh

# Run setup script
./setup.sh
```

**That's it!** The script will:
1. Update system packages
2. Install all development tools
3. Configure shell and terminal
4. Install dotfiles
5. Set up documentation

**Time:** ~10-15 minutes (depending on internet speed)

### Post-Installation

```bash
# Restart shell to apply changes
exec zsh

# Install Ruby
asdf install ruby 3.3.0
asdf global ruby 3.3.0

# Install Node.js
asdf install nodejs 20.11.1
asdf global nodejs 20.11.1

# Install Rails
gem install rails

# Verify installation
ruby -v
node -v
rails -v
```

---

## 📖 Documentation

After installation, comprehensive documentation is available:

```bash
# Quick start guide
cat ~/QUICK_START.md

# Complete tools reference
cat ~/TOOLS_REFERENCE.md
```

---

## 🎨 What's Included

### Version Management
- **asdf** with plugins for Ruby, Node.js, Postgres, Redis

### Shell & Terminal
- **Zsh** with Oh My Zsh framework
- **Starship** prompt
- **Tmux** with sensible configuration
- **Tmuxinator** for session management
- Plugins: zsh-autosuggestions, zsh-syntax-highlighting

### Modern CLI Tools
- **eza** - Modern ls replacement with icons
- **bat** - cat with syntax highlighting
- **ripgrep** - Fast recursive search
- **fzf** - Fuzzy finder
- **lazygit** - Terminal UI for git
- **btop** - Resource monitor
- **ncdu** - Disk usage analyzer
- **zoxide** - Smart directory jumper
- **GitHub CLI** - gh command

### Development Tools
- **Docker** & **Docker Compose**
- **Vim** with Rails-optimized configuration
- **Git** with extensive aliases
- Build tools and libraries for Ruby/Rails

### Dotfiles Included
- `.zshrc` - Shell configuration with 50+ aliases
- `.tmux.conf` - Tmux configuration
- `.gitconfig` - Git configuration
- `.vimrc` - Vim configuration
- `starship.toml` - Prompt configuration
- `rails.yml` - Tmuxinator Rails template

---

## 🔧 Customization

### Update Git Config

```bash
# Edit ~/.gitconfig and update:
git config --global user.name "Your Name"
git config --global user.email "your.email@example.com"
```

### Modify Dotfiles

All dotfiles are in your home directory:
- `~/.zshrc` - Shell configuration
- `~/.tmux.conf` - Tmux configuration
- `~/.gitconfig` - Git configuration
- `~/.vimrc` - Vim configuration
- `~/.config/starship.toml` - Prompt configuration

### Add Custom Aliases

Edit `~/.zshrc` and add to the aliases section:

```bash
alias myalias='my command'
```

Then reload:
```bash
source ~/.zshrc
```

---

## 💎 Rails Workflow

### Create New Project

```bash
# Using custom function (auto-configured)
rails-new myproject

# Or manually
rails new myproject --database=postgresql
cd myproject
```

### Start Development Environment

```bash
# With tmuxinator (recommended)
tmux-rails myproject

# Manual tmux session
tmux new -s myproject
```

### Common Commands

```bash
rs              # Start Rails server
rc              # Rails console
rdm             # Run migrations
migrate         # Migrate dev + test
rt              # Run tests
```

---

## 🖥️ Remote Development with RubyMine

### Setup

1. **On Windows/Mac:**
   - Download [JetBrains Gateway](https://www.jetbrains.com/remote-development/gateway/)
   - Add SSH connection to your Ubuntu server
   - Select your Rails project directory

2. **Gateway Auto-Installs:**
   - RubyMine backend on the server
   - All necessary IDE components

3. **Start Coding:**
   - Full RubyMine IDE experience
   - All processing happens on the server
   - Your local machine just displays the UI

### Benefits

- ✅ Work from any device (even weak laptops)
- ✅ Lightning-fast file access (no network lag)
- ✅ Server does all the heavy lifting
- ✅ Consistent environment across team

---

## 📦 Project Structure

```
rails-dev-environment/
├── setup.sh                    # Main setup orchestrator
├── scripts/
│   ├── install-docker.sh       # Docker installation
│   ├── install-asdf.sh         # asdf installation
│   ├── install-dev-tools.sh    # Development tools
│   ├── setup-dotfiles.sh       # Dotfiles deployment
│   └── setup-shell.sh          # Shell configuration
├── dotfiles/
│   ├── .zshrc                  # Zsh configuration
│   ├── .tmux.conf              # Tmux configuration
│   ├── .gitconfig              # Git configuration
│   ├── .vimrc                  # Vim configuration
│   ├── starship.toml           # Starship prompt config
│   └── rails.yml               # Tmuxinator Rails template
├── docs/
│   ├── QUICK_START.md          # Quick start guide
│   └── TOOLS_REFERENCE.md      # Complete tool reference
└── README.md                   # This file
```

---

## 🎯 Optimizations for Proxmox

This setup is optimized for Proxmox VMs:

- **Qemu Guest Agent** - Auto-installed and configured
- **Swap Disabled** - Optimized for 32GB RAM
- **VirtIO Support** - Full support for paravirtualized devices
- **Efficient Resource Usage** - Minimal overhead

### Recommended Proxmox VM Settings

```
Machine: q35
BIOS: SeaBIOS
CPU: host, 6 cores
RAM: 16GB (or 32GB)
Disk: VirtIO SCSI, 150GB, Write-back cache
Network: VirtIO
Qemu Agent: Enabled
```

---

## 🛠️ Troubleshooting

### Command not found after setup

```bash
exec zsh
# Or log out and log back in
```

### Ruby/Node version not switching

```bash
asdf reshim ruby
asdf reshim nodejs
```

### Docker permission denied

```bash
sudo usermod -aG docker $USER
# Log out and back in
```

### Can't access Rails server from Windows

```bash
# Server must bind to 0.0.0.0 (already configured in aliases)
rs    # Runs: rails server -b 0.0.0.0
```

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Adding New Tools

1. Add installation script to `scripts/`
2. Update `setup.sh` to call your script
3. Add documentation to `docs/TOOLS_REFERENCE.md`
4. Update this README

---

## 📝 License

MIT License - feel free to use this for personal or commercial projects.

---

## 🙏 Acknowledgments

Built with the collective wisdom of the Rails community and modern DevOps practices.

Special thanks to the maintainers of:
- asdf-vm
- Oh My Zsh
- Starship
- tmux
- All the amazing CLI tools included

---

## 📊 System Requirements

### Minimum
- Ubuntu Server 22.04 or 24.04 LTS
- 4GB RAM
- 50GB disk space
- Internet connection

### Recommended
- Ubuntu Server 24.04 LTS
- 16GB+ RAM
- 150GB+ SSD
- Gigabit network

### Optimal (Proxmox VM)
- 32GB RAM
- 200GB SSD (VirtIO)
- 6-8 CPU cores
- VirtIO network

---

## 🚦 Status

- ✅ Fully tested on Ubuntu Server 24.04 LTS
- ✅ Fully tested on Ubuntu Server 22.04 LTS
- ✅ Compatible with Proxmox 8.x
- ✅ Compatible with JetBrains Gateway
- ✅ Production-ready

---

## 📞 Support

For issues, questions, or suggestions:
- Open an issue on GitHub
- Check documentation in `~/TOOLS_REFERENCE.md`
- Consult `~/QUICK_START.md` for common tasks

---

**Made with ❤️ for Rails developers who value automation and efficiency**

---

## Quick Command Reference

```bash
# Setup
./setup.sh                    # Run full setup

# Version Management
asdf install ruby 3.3.0       # Install Ruby
asdf global ruby 3.3.0        # Set global version

# Rails
rails-new myproject           # Create new Rails app
tmux-rails myproject          # Start tmux Rails session
rs                            # Start Rails server
rc                            # Rails console
migrate                       # Run migrations

# Git
gs                            # Status
ga .                          # Stage all
gcm "message"                 # Commit
gp                            # Push
lg                            # Lazygit UI

# Tmux
tmux new -s project           # New session
tmux attach -t project        # Attach to session
Ctrl-a + |                    # Vertical split
Ctrl-a + d                    # Detach

# Docker
dcu                           # Start containers
dcl                           # View logs
dcd                           # Stop containers

# Navigation
ll                            # List files
z project                     # Jump to directory
lt                            # Tree view

# System
btop                          # Resource monitor
killport 3000                 # Kill process on port
update                        # Update all packages
```

---

**Happy Coding! 🚀💎**
