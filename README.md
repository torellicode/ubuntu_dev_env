# Rails Remote Development Environment

One-command setup for secure, optimized Rails development on remote servers. This works for remote/local development.

## Quick Start

```bash
# Install git (if not already installed)
sudo apt update -y && sudo apt install -y git

# Clone this repository
git clone https://github.com/torellicode/ubuntu_dev_env.git

# Navigate to directory
cd ubuntu-dev-env

# Make the script executable
chmod +x setup.sh

# Run setup script
./setup.sh
```

**Then logout and login** to activate everything.

## What You Get

- Ruby (latest stable)
- Node.js (latest LTS)
- Rails (latest)
- Docker
- Zsh with modern shell tools
- Security hardening (firewall, SSH lockdown)
- Performance tuning (GC optimization, network tuning)

## After Installation

```bash
# IMPORTANT: Logout/login first, then:
ruby -v
rails -v
node -v

# Create new Rails app
rails new myapp
cd myapp
bin/dev
```

## Troubleshooting

### "Command not found" after installation

**You must logout and login** (or reconnect SSH) for changes to take effect.

Can't logout? Manually activate:
```bash
source ~/.zshrc
export PATH="$HOME/.asdf/bin:$HOME/.asdf/shims:$PATH"
source $HOME/.asdf/asdf.sh
```

## Requirements

- Ubuntu 22.04 or 24.04
- Sudo access
- Internet connection

## IDE Support

Works with any remote development setup:
- VS Code Remote SSH
- vim/neovim
- Any SSH-based workflow

## Security Features

- UFW firewall (SSH only)
- Root login disabled  
- Automatic security updates
- Secure file permissions

## Performance Features

- Ruby GC tuned for Rails
- Network stack optimized
- File descriptor limits increased

## License

MIT
