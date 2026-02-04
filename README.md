# Ubuntu Rails Development Environment Setup

**Automated setup script for a complete Ruby on Rails development environment on Ubuntu.**

Installs and configures Ruby, Node.js, Rails, Docker, and modern CLI tools with security hardening and performance optimizations.

## Quick Start

### Step 1:
```bash
# Install git (if not already installed)
sudo apt install -y && sudo apt upgrade -y && sudo apt install -y git

# Clone the repo to your local machine
git clone https://github.com/torellicode/ubuntu_dev_env.git

# Change directory into the repo
cd ubuntu-dev-env

# Make the scripts executable
chmod +x setup.sh && chmod +x verify.sh

# Run the setup script
./setup.sh
```
### Step 2:
Then reload your shell:
```bash
logout
```

### Step 3:
Finally, run the verify script to verify the installation:
```bash
./verify.sh
```

## What Gets Installed

### Core Development Tools
- **asdf v0.15.0** - Version manager for Ruby and Node.js (stable Bash version)
- **Ruby** - Latest stable version
- **Node.js** - Latest LTS version
- **Rails** - Latest stable version
- **Docker** - Container platform

> **Note:** This script installs asdf v0.15.0, the last stable Bash-based version. While v0.16.0+ exists (Go rewrite), v0.15.0 is used for maximum stability and compatibility with the git-based installation method.

### Shell Environment
- **Zsh** - Modern shell with Oh My Zsh
- **zsh-autosuggestions** - Command suggestions
- **zsh-syntax-highlighting** - Syntax highlighting

### CLI Tools
- **eza** - Modern ls replacement
- **btop** - Resource monitor
- **lazygit** - Git TUI
- **zoxide** - Smart directory jumper
- **starship** - Fast prompt

### Security Hardening
- UFW firewall (SSH only)
- Root SSH login disabled
- Automatic security updates
- Secure file permissions (umask 027)

### Performance Optimizations
- Ruby GC tuning for Rails
- Network stack optimization
- Increased file descriptor limits
- Optimized memory settings

## Requirements

- Ubuntu 22.04 or 24.04
- Sudo access
- Internet connection

## Verification

After reloading your shell, verify the installation:

```bash
./verify.sh
```

Or manually check:

```bash
asdf --version
ruby -v
rails -v
node -v
docker --version
```

## Troubleshooting

### Commands not found after running setup.sh

**Solution:** Reload your shell with `exec zsh` or logout and login.

### Ruby/Rails still not available after reload

```bash
# Check if asdf is loaded
asdf --version

# If not, manually source it
source ~/.zshrc

# List installed versions
asdf list ruby
asdf list nodejs

# Ensure global versions are set
asdf global ruby <version>
asdf global nodejs <version>
```

### Docker permission denied

Docker group membership requires logout/login to take effect. After logging back in:

```bash
docker ps
```

## Usage Examples

### Create a new Rails app

```bash
rails new myapp --database=postgresql
cd myapp
bin/setup
bin/dev
```

### Install specific Ruby version

```bash
asdf install ruby 3.2.0
asdf global ruby 3.2.0
```

### Install specific Node version

```bash
asdf install nodejs 20.11.0
asdf global nodejs 20.11.0
```

## Advanced Options

### Verbose mode

Run with verbose output to debug issues:

```bash
./setup.sh -v
```

## What Gets Configured

### Shell Configuration
- `~/.zshrc` - Configured with asdf, zoxide, and starship
- `~/.bashrc` - Backup shell configuration
- `~/.ruby_env` - Ruby GC environment variables

### System Configuration
- `/etc/sysctl.d/99-rails-performance.conf` - Performance tuning
- `/etc/security/limits.conf` - File descriptor limits
- UFW firewall rules

## Uninstallation

To remove components installed by this script:

```bash
# Remove asdf and installed versions
rm -rf ~/.asdf

# Remove Oh My Zsh
rm -rf ~/.oh-my-zsh

# Remove CLI tools
sudo rm /usr/local/bin/{eza,lazygit,starship,zoxide}

# Remove Docker (optional)
sudo apt remove docker-ce docker-ce-cli containerd.io

# Restore original shell
chsh -s $(which bash)
```

## License

MIT
