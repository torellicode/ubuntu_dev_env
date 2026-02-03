# START HERE - Rails Development Environment

## Quick Overview

This package contains everything you need to automate your Rails development setup on Ubuntu Server.

## What's Included

1. **Core Files** (in this directory)
   - `setup.sh` - Main installation script (RUN THIS!)
   - `verify.sh` - Verify installation worked
   - `README.md` - Full project documentation
   - `LICENSE` - MIT License
   - `.gitignore` - Git ignore patterns

2. **scripts/** - Installation scripts
   - 5 modular installation scripts

3. **dotfiles/** - Configuration files  
   - 7 dotfiles with all your aliases and configs

4. **docs/** - Documentation (4 comprehensive guides)
   - `QUICK_START.md` - Get started fast
   - `TOOLS_REFERENCE.md` - All commands
   - `INSTALLATION.md` - Detailed setup
   - `TROUBLESHOOTING.md` - Fix issues

5. **examples/** - Template files
   - Docker Compose, .tool-versions, .env templates

## How to Use (3 Steps)

### Step 1: Upload to GitHub

On your Windows machine or anywhere with git:

```bash
cd /path/to/these/files
git init
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/YOUR_USERNAME/rails-dev-environment.git
git push -u origin main
```

### Step 2: Clone on Ubuntu Server

```bash
ssh username@your-server-ip
git clone https://github.com/YOUR_USERNAME/rails-dev-environment.git
cd rails-dev-environment
```

### Step 3: Run Setup

```bash
./setup.sh
# Wait 10-15 minutes
exec zsh
# Done!
```

## What Gets Installed

- asdf (version manager for Ruby, Node.js, etc.)
- Docker & Docker Compose
- Zsh + Oh My Zsh
- 20+ modern CLI tools (eza, bat, ripgrep, lazygit, etc.)
- Tmux with custom config
- Complete dotfiles with 50+ aliases
- Full documentation in your home directory

## After Installation

Read the quick start guide:
```bash
cat ~/QUICK_START.md
```

Install Ruby and Rails:
```bash
asdf install ruby 3.3.0
asdf global ruby 3.3.0
gem install rails
```

Create your first project:
```bash
rails-new my-app
```

## Need Help?

- **Quick Start:** `docs/QUICK_START.md`
- **All Commands:** `docs/TOOLS_REFERENCE.md`  
- **Installation Help:** `docs/INSTALLATION.md`
- **Problems?** `docs/TROUBLESHOOTING.md`

## Key Features

✅ One-command installation (./setup.sh)
✅ 20+ professional tools
✅ RubyMine Remote Development ready
✅ Complete documentation
✅ 50+ time-saving aliases
✅ Optimized for Proxmox VMs
✅ Production-ready workflows

---

**Everything is ready to go. Just upload to GitHub and deploy!**
