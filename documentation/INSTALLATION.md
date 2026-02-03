# Rails Development Environment - Installation Guide

This guide walks you through the complete installation process from a fresh Ubuntu Server installation to a fully-configured Rails development environment.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Initial Server Setup](#initial-server-setup)
3. [Running the Installation](#running-the-installation)
4. [Post-Installation Setup](#post-installation-setup)
5. [Verification](#verification)
6. [Connecting with RubyMine](#connecting-with-rubymine)
7. [Creating Your First Project](#creating-your-first-project)
8. [Next Steps](#next-steps)

---

## Prerequisites

### Required
- Fresh Ubuntu Server LTS installation (22.04 or 24.04)
- SSH access to the server
- User account with sudo privileges
- Internet connection
- At least 4GB RAM (16GB+ recommended)
- At least 50GB disk space (150GB+ recommended)

### Optional but Recommended
- Proxmox VM with recommended settings (see README.md)
- SSH key authentication configured
- Static IP address assigned

---

## Initial Server Setup

### 1. Connect to Your Server

From Windows, using PowerShell or Terminal:

```powershell
ssh username@your-server-ip
```

Or use PuTTY with your server's IP address.

### 2. Update System

```bash
sudo apt update
sudo apt upgrade -y
```

### 3. Install Git

```bash
sudo apt install -y git
```

### 4. (Optional) Set Up SSH Keys

On your Windows machine, generate SSH key (if you haven't already):

```powershell
ssh-keygen -t ed25519 -C "your_email@example.com"
```

Copy public key to server:

```powershell
type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh username@your-server-ip "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
```

On Ubuntu server, set permissions:

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

---

## Running the Installation

### 1. Clone the Repository

```bash
cd ~
git clone https://github.com/YOUR_USERNAME/rails-dev-environment.git
cd rails-dev-environment
```

### 2. Review the Setup Script

(Optional) Review what will be installed:

```bash
cat setup.sh
ls scripts/
```

### 3. Run the Setup

```bash
./setup.sh
```

**What happens:**
- System packages are updated
- Essential build tools are installed
- Docker is installed and configured
- asdf version manager is installed
- Modern CLI tools are installed (eza, bat, ripgrep, etc.)
- Shell is configured (Zsh, Oh My Zsh, Starship)
- Tmux is configured
- Dotfiles are installed
- Documentation is copied to your home directory

**Duration:** 10-15 minutes depending on internet speed

### 4. Watch for Errors

The script has colored output:
- 🔵 Blue = Info
- 🟢 Green = Success
- 🟡 Yellow = Warning
- 🔴 Red = Error

If you see red errors, the script will stop. Read the error message and fix the issue, then run `./setup.sh` again (it's safe to run multiple times).

---

## Post-Installation Setup

### 1. Restart Your Shell

**IMPORTANT:** You must restart your shell for changes to take effect.

```bash
exec zsh
```

Or log out and log back in:

```bash
exit
# Then SSH back in
ssh username@your-server-ip
```

### 2. Verify Installation

Run the verification script:

```bash
cd ~/rails-dev-environment
./verify.sh
```

This checks that all tools are installed correctly.

### 3. Install Ruby

```bash
# Install Ruby 3.3.0
asdf install ruby 3.3.0

# Set as global default
asdf global ruby 3.3.0

# Verify
ruby -v
# Should output: ruby 3.3.0
```

**Note:** First Ruby installation takes 5-10 minutes (it compiles from source).

### 4. Install Node.js

```bash
# Install Node.js 20.11.1
asdf install nodejs 20.11.1

# Set as global default
asdf global nodejs 20.11.1

# Verify
node -v
# Should output: v20.11.1
```

### 5. Install Rails

```bash
# Install Rails gem
gem install rails

# Verify
rails -v
# Should output: Rails 7.x.x
```

### 6. Configure Git

Edit `~/.gitconfig` with your information:

```bash
vim ~/.gitconfig
```

Update these lines:

```
[user]
    name = Your Actual Name
    email = your.email@example.com
```

Save and exit (in vim: press `Esc`, type `:wq`, press `Enter`).

Or use git commands:

```bash
git config --global user.name "Your Actual Name"
git config --global user.email "your.email@example.com"
```

### 7. (Optional) Install Global Gitignore

```bash
cp ~/rails-dev-environment/dotfiles/.gitignore_global ~/.gitignore_global
git config --global core.excludesfile ~/.gitignore_global
```

---

## Verification

### Check Installed Tools

```bash
# Version managers
asdf --version
ruby -v
node -v
gem -v

# Docker
docker --version
docker compose version

# Shell tools
zsh --version
tmux -V
eza --version
batcat --version
rg --version
fzf --version
lazygit --version

# Check default shell
echo $SHELL
# Should be: /usr/bin/zsh or /bin/zsh
```

### Check Services

```bash
# Docker service
systemctl status docker

# Qemu Guest Agent (if on Proxmox)
systemctl status qemu-guest-agent
```

### Check Dotfiles

```bash
ls -la ~ | grep "^\."
# Should see: .zshrc, .tmux.conf, .gitconfig, .vimrc
```

### Test Aliases

```bash
# List files
ll

# Git status (in any git repo)
gs

# Should see custom prompt with starship
# (shows directory, git branch if in repo, etc.)
```

---

## Connecting with RubyMine

### On Windows Machine

1. **Download JetBrains Gateway**
   - Visit: https://www.jetbrains.com/remote-development/gateway/
   - Download for Windows
   - Install

2. **Launch Gateway**
   - Open JetBrains Gateway
   - Click "New Connection"

3. **Configure SSH Connection**
   - **Host:** your-server-ip
   - **Port:** 22
   - **Username:** your-username
   - **Authentication:** SSH Key (or Password)
   - Click "Check Connection and Continue"

4. **Select Project Directory**
   - Gateway shows your home directory
   - Navigate to where you'll create projects (e.g., `/home/username/projects`)
   - Click "Download IDE and Connect"

5. **Wait for Backend Installation**
   - Gateway downloads and installs RubyMine backend (~2-3 minutes)
   - RubyMine opens automatically

6. **Start Coding**
   - Full RubyMine IDE running remotely
   - Terminal connects to your Ubuntu server
   - All file operations are instant (no network lag)

---

## Creating Your First Project

### Using the Quick Function

```bash
# Create projects directory
mkdir -p ~/projects
cd ~/projects

# Create new Rails app
rails-new my-first-app
```

This automatically:
- Creates Rails app with PostgreSQL
- Initializes git repository
- Makes initial commit
- Changes into the directory

### Manual Creation

```bash
mkdir -p ~/projects
cd ~/projects

# Create Rails app
rails new my-first-app --database=postgresql

# Enter directory
cd my-first-app

# Create .tool-versions
echo "ruby 3.3.0" > .tool-versions
echo "nodejs 20.11.1" >> .tool-versions

# Initialize git
git init
git add .
git commit -m "Initial commit"
```

### Set Up Database with Docker

```bash
# Copy example docker-compose
cp ~/rails-dev-environment/examples/docker-compose.yml .

# Start services
docker compose up -d

# Wait for PostgreSQL to be ready (5-10 seconds)
sleep 10

# Update config/database.yml
vim config/database.yml
```

Update the development section:

```yaml
development:
  adapter: postgresql
  encoding: unicode
  host: localhost
  port: 5432
  username: myapp
  password: password
  database: my_first_app_development
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
```

Create database:

```bash
rails db:create
rails db:migrate
```

### Start Development Server

```bash
# Start Rails server (accessible from Windows)
rs

# Or in tmux session for better organization
tmux new -s my-first-app

# Inside tmux, split panes:
Ctrl-a + |    # Split vertically

# In left pane: start server
rs

# In right pane: Rails console
rc
```

Access from Windows browser: `http://your-server-ip:3000`

---

## Next Steps

### Read the Documentation

```bash
# Quick start guide
cat ~/QUICK_START.md

# Complete tool reference
cat ~/TOOLS_REFERENCE.md
```

### Learn Tmux

```bash
# Create a session
tmux new -s learning

# Practice key bindings:
Ctrl-a + |        # Vertical split
Ctrl-a + -        # Horizontal split
Ctrl-a + h/j/k/l  # Navigate panes
Ctrl-a + d        # Detach

# Reattach
tmux attach -t learning
```

### Customize Your Environment

```bash
# Edit shell config
vim ~/.zshrc

# Edit tmux config
vim ~/.tmux.conf

# Edit vim config
vim ~/.vimrc

# After editing, reload:
source ~/.zshrc           # For zsh
tmux source ~/.tmux.conf  # For tmux (inside tmux)
```

### Install Additional Tools

```bash
# Add more asdf plugins
asdf plugin list all    # See all available
asdf plugin add python
asdf plugin add golang

# Install additional gems
gem install rubocop     # Ruby linter
gem install solargraph  # Ruby language server
gem install pry         # Better REPL
```

### Set Up GitHub CLI

```bash
# Authenticate with GitHub
gh auth login

# Create a repo for your project
cd ~/projects/my-first-app
gh repo create my-first-app --public --source=. --remote=origin --push
```

---

## Common Post-Installation Tasks

### Adding SSH Key to GitHub

```bash
# Generate SSH key (if you haven't)
ssh-keygen -t ed25519 -C "your_email@example.com"

# Copy public key
cat ~/.ssh/id_ed25519.pub

# Add to GitHub:
# 1. Go to github.com/settings/keys
# 2. Click "New SSH key"
# 3. Paste the key
```

### Setting Up Automatic Backups

```bash
# In your Rails projects, commit regularly
gs              # Check status
ga .            # Stage all
gcm "message"   # Commit
gp              # Push to GitHub
```

### Creating Project Templates

```bash
# Create a tmuxinator template for your project
tmuxinator new my-first-app

# Edit the template
tmuxinator edit my-first-app
```

---

## Troubleshooting

See `TROUBLESHOOTING.md` for detailed troubleshooting guide.

### Quick Fixes

**Shell not changed to zsh:**
```bash
chsh -s $(which zsh)
# Log out and back in
```

**asdf commands not found:**
```bash
source ~/.zshrc
# Or: exec zsh
```

**Docker permission denied:**
```bash
sudo usermod -aG docker $USER
# Log out and back in
```

**Rails server not accessible from Windows:**
```bash
# Check firewall
sudo ufw status

# If active, allow port 3000
sudo ufw allow 3000

# Make sure server binds to 0.0.0.0 (the rs alias does this)
rails server -b 0.0.0.0
```

---

## Getting Help

- **Documentation:** `cat ~/TOOLS_REFERENCE.md`
- **GitHub Issues:** Report issues on the repository
- **Man pages:** `man <command>`
- **Tool help:** `<command> --help`

---

**Installation complete! You're ready to build amazing Rails applications! 🚀**
