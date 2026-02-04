# Rails Remote Development Environment

**One-command setup for secure, optimized Rails development on remote servers.**

## Quick Start

```bash
chmod +x setup.sh
./setup.sh
```

**Then LOGOUT and LOGIN** to activate everything.

## What You Get

- ✅ Ruby, Node.js, Rails (latest stable versions)
- ✅ asdf version manager
- ✅ Docker
- ✅ Zsh with modern shell tools
- ✅ **Security**: Firewall, SSH hardening, auto-updates
- ✅ **Performance**: Ruby GC tuning, network optimization

## After Installation

**CRITICAL: You MUST logout/login (or reconnect SSH)**

```bash
# After logout/login:
ruby -v
rails -v
node -v

# Create new Rails app:
rails new myapp
cd myapp
bin/dev
```

## Why Logout is Required

The script installs:
- Zsh as your default shell
- asdf in your PATH
- Docker group membership
- Environment variables

These only activate after you start a new login session.

## Manual Activation (If You Can't Logout)

```bash
# Only if you absolutely cannot logout:
source ~/.zshrc
export ASDF_DIR="$HOME/.asdf"
export PATH="$ASDF_DIR/bin:$ASDF_DIR/shims:$PATH"
source $HOME/.asdf/asdf.sh

# Then verify:
ruby -v
rails -v
```

## Troubleshooting

### "Command not found" after running script

**Solution:** Logout and login. The script succeeded - your shell just needs to reload.

### Ruby/Rails not working after logout

```bash
# Verify asdf loaded:
asdf --version

# List installed versions:
asdf list ruby
asdf list nodejs

# Set global versions:
asdf global ruby 3.3.6
asdf global nodejs 22.12.0
```

## What Gets Secured

- UFW firewall (SSH only, all else blocked)
- Root SSH login disabled
- Automatic security updates enabled
- Secure file permissions (umask 027)

## What Gets Optimized

- Ruby GC tuned for Rails apps
- Network stack optimized (4096 connections)
- File descriptor limit: 65,536
- Memory: swappiness 10, optimized dirty ratios

## Requirements

- Ubuntu 22.04 or 24.04
- Sudo access
- Internet connection

## Works With Any IDE

- VS Code Remote SSH
- JetBrains Gateway
- vim/neovim
- Any SSH-based workflow

## License

MIT
