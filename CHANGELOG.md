# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [1.0.0] - 2026-02-02

### Added
- Initial release of Rails Development Environment automated setup
- Main setup script (`setup.sh`) with colored output and error handling
- Docker installation and configuration
- asdf version manager with Ruby, Node.js, Postgres, and Redis plugins
- Zsh with Oh My Zsh framework
- Modern CLI tools: eza, bat, ripgrep, fzf, lazygit, btop, ncdu, zoxide
- Starship prompt configuration
- Tmux with custom configuration and Tmuxinator
- GitHub CLI (gh)
- Comprehensive dotfiles:
  - `.zshrc` with 50+ aliases and custom functions
  - `.tmux.conf` with optimized settings
  - `.gitconfig` with extensive aliases
  - `.vimrc` for Rails development
  - `starship.toml` for prompt customization
  - `rails.yml` tmuxinator template
- Documentation:
  - `QUICK_START.md` - Getting started guide
  - `TOOLS_REFERENCE.md` - Complete tool reference
  - `INSTALLATION.md` - Detailed installation guide
  - `TROUBLESHOOTING.md` - Common issues and solutions
  - `CONTRIBUTING.md` - Contribution guidelines
- Example files:
  - `docker-compose.yml` for Rails projects
  - `.tool-versions` template
  - `.env.example` template
- Verification script (`verify.sh`) to check installation
- Optimizations for Proxmox VMs (Qemu Guest Agent, swap disabled)
- Full RubyMine Remote Development support

### Features
- One-command installation
- Idempotent scripts (safe to run multiple times)
- Automatic documentation installation
- Smart aliases and functions for Rails development
- Complete Git workflow optimization
- Docker Compose integration for development services
- SSH-based remote development ready
- 32GB RAM optimization

### Documentation
- README with quick start and comprehensive overview
- Detailed tools reference with all commands
- Installation guide with step-by-step instructions
- Troubleshooting guide for common issues
- Contributing guide for developers

---

## [Unreleased]

### Planned
- Add automated testing for installation scripts
- Add support for additional languages (Python, Go, Rust)
- Add database migration automation
- Add CI/CD integration examples
- Add backup and restore scripts
- Add development environment profiles (frontend, backend, fullstack)
- Add custom tmuxinator templates for different project types
- Add integration with popular Rails testing frameworks
- Add support for WSL2 on Windows
- Add support for macOS (via Homebrew)

---

## Version History

- **1.0.0** (2026-02-02) - Initial public release

---

## How to Update

When new versions are released:

```bash
cd ~/rails-dev-environment
git pull origin main
./setup.sh
exec zsh
```

The setup script is idempotent, so it's safe to run multiple times.

---

## Migration Guide

### Upgrading from Fresh Installation

If you installed before version 1.0.0, you can safely:

1. Backup your current dotfiles:
   ```bash
   cp ~/.zshrc ~/.zshrc.backup
   cp ~/.tmux.conf ~/.tmux.conf.backup
   ```

2. Pull latest changes:
   ```bash
   cd ~/rails-dev-environment
   git pull origin main
   ```

3. Re-run setup:
   ```bash
   ./setup.sh
   ```

4. Review and merge any custom changes from your backups.

---

**For detailed changes, see individual commit messages on GitHub.**
