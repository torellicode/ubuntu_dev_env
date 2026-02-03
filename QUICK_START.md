# Rails Development Environment - Quick Start Guide

Welcome to your fully automated Rails development environment! This guide will get you up and running in minutes.

---

## First Steps (After Running setup.sh)

### 1. Restart Your Shell

The setup script has configured your shell, but you need to reload it:

```bash
exec zsh
```

Or simply log out and log back in.

### 2. Install Ruby

```bash
# Install Ruby 3.3.0 (recommended)
asdf install ruby 3.3.0

# Set as global default
asdf global ruby 3.3.0

# Verify installation
ruby -v
```

### 3. Install Node.js

```bash
# Install Node.js 20.11.1 (recommended)
asdf install nodejs 20.11.1

# Set as global default
asdf global nodejs 20.11.1

# Verify installation
node -v
```

### 4. Install Rails

```bash
# Install Rails gem
gem install rails

# Verify installation
rails -v
```

---

## Creating Your First Rails Project

### Quick Method (Using Custom Function)

```bash
# Create new Rails project with PostgreSQL
rails-new myproject

# This automatically:
# - Creates Rails app with PostgreSQL
# - Initializes git repository
# - Makes initial commit
```

### Manual Method

```bash
# Create Rails app
rails new myproject --database=postgresql

# Navigate to project
cd myproject

# Create .tool-versions file
echo "ruby 3.3.0" > .tool-versions
echo "nodejs 20.11.1" >> .tool-versions

# Initialize git
git init
git add .
git commit -m "Initial commit"
```

---

## Starting Your Development Environment

### Option 1: Using Tmuxinator (Recommended)

This creates a complete development environment with multiple panes:

```bash
# Start Rails session with tmuxinator
cd ~/projects/myproject
tmux-rails myproject
```

This opens:
- Window 1: Text editor (vim)
- Window 2: Rails server + Sidekiq
- Window 3: Rails console
- Window 4: Log viewer
- Window 5: Lazygit
- Window 6: General terminal

**Navigate between windows:** `Ctrl-a + n` (next) or `Ctrl-a + p` (previous)

### Option 2: Manual Tmux Setup

```bash
# Start a new tmux session
tmux new -s myproject

# Split vertically
Ctrl-a + |

# Split horizontally
Ctrl-a + -

# Navigate between panes
Ctrl-a + h/j/k/l
```

In different panes, run:
- Pane 1: `rs` (Rails server)
- Pane 2: `rc` (Rails console)
- Pane 3: `tail -f log/development.log`

### Option 3: Simple (No Tmux)

```bash
cd ~/projects/myproject
rs    # Start Rails server
```

Access at: `http://your-server-ip:3000`

---

## Essential Daily Commands

### Navigation

```bash
# Smart directory jumping (after using directories a few times)
z myproject          # Jumps to ~/projects/myproject

# List files beautifully
ll

# Tree view
lt

# Go to project root
cd ~/projects/myproject
```

### Git Workflow

```bash
# Status
gs

# Add all changes
ga .

# Commit
gcm "Add user authentication"

# Push
gp

# Or use interactive git UI
lg
```

### Rails Development

```bash
# Generate model
rails g model User name:string email:string

# Run migrations (both dev and test)
migrate

# Start server (accessible from your Windows machine)
rs

# Rails console
rc

# Run tests
rt

# View routes
rr
```

### Database (Using Docker)

Create `docker-compose.yml` in your project:

```yaml
version: '3.8'

services:
  postgres:
    image: postgres:16
    environment:
      POSTGRES_USER: myproject
      POSTGRES_PASSWORD: password
      POSTGRES_DB: myproject_development
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"

volumes:
  postgres_data:
```

Start services:

```bash
dcu -d    # Start in background
dcl       # View logs
```

Update `config/database.yml`:

```yaml
default: &default
  adapter: postgresql
  encoding: unicode
  host: localhost
  username: myproject
  password: password
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>

development:
  <<: *default
  database: myproject_development

test:
  <<: *default
  database: myproject_test
```

Then:

```bash
rails db:create
rails db:migrate
```

---

## Connecting with RubyMine Remote Development

### On Your Windows Machine

1. **Download JetBrains Gateway**
   - Visit: https://www.jetbrains.com/remote-development/gateway/
   - Download and install

2. **Add SSH Connection**
   - Open Gateway
   - Click "New Connection"
   - Enter your Ubuntu server details:
     - Host: `your-server-ip`
     - Port: `22`
     - Username: `your-username`

3. **Select Project**
   - Gateway will connect and show your home directory
   - Navigate to `~/projects/myproject`
   - Click "Start IDE and Connect"

4. **Gateway Auto-Installs RubyMine Backend**
   - First connection takes 2-3 minutes
   - RubyMine IDE opens
   - Everything runs on the server!

### Using RubyMine

Once connected:
- **Terminal:** Opens directly on your Ubuntu server
- **Rails Server:** Start from RubyMine, accessible via port forwarding
- **Debugging:** Set breakpoints normally, everything works remotely
- **Git:** All git operations happen server-side

---

## Tmux Quick Reference

### Sessions

```bash
tmux new -s myproject    # New session
tmux ls                  # List sessions
tmux attach -t myproject # Attach to session
Ctrl-a + d               # Detach from session
```

### Panes

```bash
Ctrl-a + |               # Split vertically
Ctrl-a + -               # Split horizontally
Ctrl-a + h/j/k/l         # Navigate panes
Ctrl-a + x               # Kill current pane
```

### Windows

```bash
Ctrl-a + c               # New window
Ctrl-a + n               # Next window
Ctrl-a + p               # Previous window
Ctrl-a + ,               # Rename window
```

---

## Common Workflows

### Starting Your Day

```bash
# Connect via SSH
ssh your-username@your-server-ip

# Attach to existing tmux session
tmux attach -t myproject

# Or start new session
tmux-rails myproject

# Pull latest changes
gpl

# Update dependencies
bi

# Migrate database
migrate

# Start server (already in tmux pane)
rs
```

### Working on a Feature

```bash
# Create feature branch
gcb feature/user-authentication

# Make changes...

# Check status
gs

# Stage and commit
ga .
gcm "Implement user authentication"

# Push to origin
gp

# Create pull request
gh pr create
```

### Debugging

```bash
# View logs
tail -f log/development.log

# Or use tmuxinator setup (logs in separate pane)

# Rails console for testing
rc

# Check running processes
btop

# Check what's on port 3000
ports | grep 3000

# Kill stuck Rails server
killport 3000
```

### Database Tasks

```bash
# Create databases
rails db:create

# Run migrations
migrate

# Seed database
rds

# Reset database (drop, create, migrate, seed)
rdrs

# Rollback migration
rdr
```

---

## Pro Tips

### 1. Use Persistent Tmux Sessions

Always work in tmux. Your work survives:
- SSH disconnections
- Closing your laptop
- Network issues

```bash
# Create session on Monday
tmux new -s work

# Disconnect accidentally? No problem!
# Tuesday morning:
tmux attach -t work
# Everything is still running!
```

### 2. Smart Directory Navigation with Zoxide

After visiting directories a few times:

```bash
# Instead of: cd ~/projects/myproject
z proj          # Jumps there automatically

# Multiple matches? Interactive selection
zi proj
```

### 3. Fuzzy Finding

- **Ctrl-r** - Search command history (type to filter)
- **Ctrl-t** - Search files in current directory
- **Alt-c** - Change directory interactively

### 4. Git with Lazygit

For complex git operations, use `lg`:
- Visual branch history
- Interactive staging
- Easy conflict resolution
- Stash management

### 5. Multiple Projects

Keep projects organized:

```bash
mkdir ~/projects
cd ~/projects

# Each project gets:
# 1. Its own directory
# 2. Its own .tool-versions file
# 3. Its own tmux session
# 4. Its own tmuxinator config (optional)
```

### 6. Background Services with Docker

Don't install Postgres/Redis/etc. locally:
- Use Docker Compose
- Keep your system clean
- Easy to recreate/reset
- Matches production better

---

## Keyboard Shortcuts Cheat Sheet

### Tmux
```
Prefix: Ctrl-a

Ctrl-a + |          Vertical split
Ctrl-a + -          Horizontal split
Ctrl-a + h/j/k/l    Navigate panes
Ctrl-a + c          New window
Ctrl-a + d          Detach session
```

### Shell
```
Ctrl-r              Search history
Ctrl-t              Find file
Alt-c               Change directory
Tab                 Auto-complete
Ctrl-l              Clear screen
Ctrl-u              Clear line
```

### Vim (Basic)
```
i                   Insert mode
Esc                 Normal mode
:w                  Save
:q                  Quit
:wq                 Save and quit
Space + w           Save (custom)
Space + q           Quit (custom)
```

---

## Troubleshooting

### "Command not found" after setup

```bash
# Restart shell
exec zsh

# Or log out and back in
```

### Rails server won't start

```bash
# Check if port is in use
ports | grep 3000

# Kill process on port
killport 3000
```

### Ruby/Node version not switching

```bash
# Make sure .tool-versions exists
cat .tool-versions

# Reshim asdf
asdf reshim ruby
asdf reshim nodejs
```

### Can't access Rails server from Windows

```bash
# Make sure server is bound to 0.0.0.0, not localhost
rs    # This runs: rails server -b 0.0.0.0

# Check firewall on Ubuntu
sudo ufw status

# If firewall is active, allow port 3000
sudo ufw allow 3000
```

### Docker permission denied

```bash
# Add yourself to docker group
sudo usermod -aG docker $USER

# Log out and back in, or:
newgrp docker
```

### Tmux mouse not working

Tmux mouse support is already enabled in the config. Try:
```bash
# Reload tmux config
Ctrl-a + r
```

---

## Next Steps

1. **Read Full Documentation**
   ```bash
   cat ~/TOOLS_REFERENCE.md
   ```

2. **Customize Your Setup**
   - Edit `~/.zshrc` for shell customization
   - Edit `~/.tmux.conf` for tmux customization
   - Edit `~/.gitconfig` with your name/email

3. **Create Your First Project**
   ```bash
   rails-new my-awesome-app
   cd my-awesome-app
   tmux-rails my-awesome-app
   ```

4. **Connect with RubyMine**
   - Install JetBrains Gateway on Windows
   - Connect to this server
   - Open your project
   - Start coding!

---

## Getting Help

### Man Pages
```bash
man tmux
man git
```

### Tool Help
```bash
git help <command>
rails --help
asdf --help
```

### Vim Tutorial
```bash
vimtutor    # Interactive vim tutorial
```

### Online Resources
- Tmux: https://tmuxcheatsheet.com/
- Rails Guides: https://guides.rubyonrails.org/
- asdf: https://asdf-vm.com/

---

**You're all set! Happy coding! 🚀**

For detailed tool documentation: `cat ~/TOOLS_REFERENCE.md`
