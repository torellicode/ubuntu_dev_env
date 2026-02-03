# Rails Development Environment - Tools Reference

This document provides a comprehensive reference for all tools installed in your Rails development environment.

---

## Table of Contents

1. [Version Management (asdf)](#version-management-asdf)
2. [Shell & Terminal (Zsh, Tmux)](#shell--terminal)
3. [Development Tools](#development-tools)
4. [File & System Navigation](#file--system-navigation)
5. [Git & Version Control](#git--version-control)
6. [Docker & Containers](#docker--containers)
7. [Rails & Ruby Specific](#rails--ruby-specific)
8. [Text Editing (Vim)](#text-editing-vim)
9. [Custom Functions & Aliases](#custom-functions--aliases)

---

## Version Management (asdf)

**asdf** is a universal version manager for Ruby, Node.js, Postgres, Redis, and more.

### Basic Commands

```bash
# List all available plugins
asdf plugin list all

# Add a plugin
asdf plugin add ruby
asdf plugin add nodejs
asdf plugin add postgres
asdf plugin add redis

# List installed versions
asdf list ruby
asdf list nodejs

# Install a specific version
asdf install ruby 3.3.0
asdf install nodejs 20.11.1

# Set global version (applies everywhere)
asdf global ruby 3.3.0
asdf global nodejs 20.11.1

# Set local version (for current directory only)
asdf local ruby 3.3.0

# Show current version
asdf current ruby
asdf current nodejs

# Update asdf
asdf update

# Update all plugins
asdf plugin update --all
```

### Using .tool-versions

Create a `.tool-versions` file in your project root:

```
ruby 3.3.0
nodejs 20.11.1
postgres 16.1
```

When you `cd` into the directory, asdf automatically switches to these versions.

---

## Shell & Terminal

### Zsh (Shell)

Your default shell with Oh My Zsh framework installed.

**Plugins Enabled:**
- git - Git aliases and completions
- docker - Docker completions
- rails - Rails aliases
- ruby - Ruby completions
- bundler - Bundler completions
- zsh-autosuggestions - Command suggestions as you type
- zsh-syntax-highlighting - Syntax highlighting for commands

**Key Features:**
- Auto-complete with Tab
- Command history search with Up/Down arrows
- Smart command suggestions (gray text as you type)
- Press → to accept suggestion

### Tmux (Terminal Multiplexer)

Tmux allows you to run multiple terminal sessions in one SSH connection.

**Basic Commands:**

```bash
# Start new session
tmux

# Start named session
tmux new -s myproject

# List sessions
tmux ls

# Attach to session
tmux attach -t myproject

# Detach from session (inside tmux)
Ctrl-a + d

# Kill session
tmux kill-session -t myproject
```

**Key Bindings:**

All tmux commands start with the prefix: `Ctrl-a`

```
Ctrl-a + |          Split pane vertically
Ctrl-a + -          Split pane horizontally
Ctrl-a + h/j/k/l    Navigate panes (vim keys)
Ctrl-a + c          Create new window
Ctrl-a + n          Next window
Ctrl-a + p          Previous window
Ctrl-a + d          Detach session
Ctrl-a + r          Reload config
```

**Mouse Support Enabled:**
- Click to switch panes
- Drag to resize panes
- Scroll with mouse wheel

### Tmuxinator (Session Manager)

Automate tmux layouts for your projects.

```bash
# Start Rails session
tmuxinator start rails name=myproject

# Create new template
tmuxinator new mytemplate

# List templates
tmuxinator list

# Edit template
tmuxinator edit rails
```

---

## Development Tools

### eza (Better ls)

Modern replacement for `ls` with icons and git integration.

```bash
# Basic listing
eza

# Long format with all files
eza -alh

# With git status
eza -alh --git

# Tree view
eza --tree --level=2

# Aliases available:
ll    # eza -alh --git --icons
ls    # eza --icons
la    # eza -a --icons
lt    # eza --tree --level=2 --icons
```

### bat (Better cat)

Syntax-highlighted file viewer.

```bash
# View file with syntax highlighting
bat filename.rb

# Alias available:
cat filename.rb    # Actually runs 'batcat'
```

### ripgrep (Better grep)

Blazingly fast search tool.

```bash
# Search for text in current directory
rg "search term"

# Search in specific file types
rg "search term" -t ruby

# Search and show context
rg "search term" -C 3

# Case insensitive
rg "search term" -i

# Alias available:
grep "term"    # Actually runs 'rg'
```

### fzf (Fuzzy Finder)

Interactive fuzzy search for files and history.

```bash
# Search command history
Ctrl-r

# Search files in current directory
Ctrl-t

# Change directory interactively
Alt-c
```

### btop (System Monitor)

Beautiful resource monitor.

```bash
# Launch btop
btop

# Alias available:
top    # Runs btop instead
```

### ncdu (Disk Usage Analyzer)

Interactive disk usage analyzer.

```bash
# Analyze current directory
ncdu

# Analyze specific directory
ncdu /path/to/dir

# Alias available:
du    # Runs ncdu
```

### lazygit (Git TUI)

Terminal UI for git.

```bash
# Launch lazygit
lazygit

# Alias available:
lg
```

**In lazygit:**
- `h/j/k/l` - Navigate
- `Space` - Stage/unstage
- `c` - Commit
- `P` - Push
- `p` - Pull
- `?` - Help

### GitHub CLI (gh)

Command-line tool for GitHub.

```bash
# Authenticate with GitHub
gh auth login

# Create a repo
gh repo create myproject

# Clone a repo
gh repo clone username/repo

# Create a pull request
gh pr create

# View pull requests
gh pr list

# View issues
gh issue list
```

### zoxide (Smart cd)

Learns your directory patterns and jumps intelligently.

```bash
# After visiting a directory a few times:
z projects    # Jumps to ~/projects or most frequent match

# Interactive selection if multiple matches
zi projects

# Alias:
cd    # Actually uses zoxide (z)
```

### Starship (Prompt)

Fast, customizable prompt showing git status, versions, etc.

The prompt automatically shows:
- Current directory
- Git branch and status
- Ruby version (when in Ruby project)
- Node.js version (when in Node project)
- Docker context
- Command execution time

---

## File & System Navigation

### Basic Navigation

```bash
# Go to home
cd ~

# Go to previous directory
cd -

# Create directory and enter it
mkcd dirname    # Custom function

# Show disk usage
diskspace

# Show memory usage
meminfo
```

### File Extraction

```bash
# Extract any archive type
extract filename.tar.gz
extract filename.zip
extract filename.7z
```

Supports: tar.gz, tar.bz2, zip, rar, 7z, gz, bz2, and more.

---

## Git & Version Control

### Git Aliases

```bash
# Status
gs                # git status
g                 # git (prefix for any git command)

# Add & Commit
ga                # git add
gc                # git commit
gcm "message"     # git commit -m "message"

# Branches
gb                # git branch
gcb branchname    # git checkout -b branchname
gco branchname    # git checkout branchname

# Push & Pull
gp                # git push
gpl               # git pull

# Logs & Diffs
gl                # git log (pretty graph)
glog              # git log (oneline graph)
gd                # git diff

# Stash
gst               # git stash
gstp              # git stash pop

# Utilities
lg                # lazygit (interactive git UI)
```

### Advanced Git Aliases

```bash
git unstage       # Unstage files
git last          # Show last commit
git visual        # Visual log with graph
git amend         # Amend last commit (no edit)
git undo          # Undo last commit, keep changes
git cleanup       # Delete merged branches
git contributors  # List all contributors
git branches      # Show all branches
git remotes       # Show all remotes
```

---

## Docker & Containers

### Docker Commands

```bash
# Docker aliases
d                 # docker
dps               # docker ps
dpsa              # docker ps -a
di                # docker images
drm <id>          # docker rm <id>
drmi <id>         # docker rmi <id>
dexec <id> bash   # docker exec -it <id> bash

# Docker Compose
dc                # docker compose
dcu               # docker compose up
dcd               # docker compose down
dcr               # docker compose restart
dcl               # docker compose logs -f
```

### Example Docker Compose for Rails

Create `docker-compose.yml`:

```yaml
version: '3.8'

services:
  postgres:
    image: postgres:16
    environment:
      POSTGRES_PASSWORD: password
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

Start with: `dcu -d`

---

## Rails & Ruby Specific

### Rails Aliases

```bash
# Bundle commands
be                # bundle exec
bi                # bundle install
bu                # bundle update

# Rails server & console
rs                # rails server -b 0.0.0.0
rc                # rails console

# Database
rdm               # rails db:migrate
rdr               # rails db:rollback
rds               # rails db:seed
rdrs              # rails db:reset
rdt               # RAILS_ENV=test rails db:migrate
migrate           # Migrate both dev and test

# Testing
rt                # rails test

# Routes
rr                # rails routes
```

### Custom Rails Functions

```bash
# Create new Rails project with PostgreSQL
rails-new myproject

# Start tmux Rails session
tmux-rails myproject
```

### Kill Process on Port

```bash
# Kill Rails server stuck on port 3000
killport 3000
```

---

## Text Editing (Vim)

Basic vim is configured with sensible defaults.

### Essential Vim Commands

**Modes:**
- `i` - Insert mode (start typing)
- `Esc` - Normal mode (navigation)
- `v` - Visual mode (selection)
- `:` - Command mode

**Basic Navigation:**
- `h/j/k/l` - Left/Down/Up/Right
- `w` - Next word
- `b` - Previous word
- `gg` - Top of file
- `G` - Bottom of file
- `0` - Start of line
- `$` - End of line

**Editing:**
- `x` - Delete character
- `dd` - Delete line
- `yy` - Copy line
- `p` - Paste
- `u` - Undo
- `Ctrl-r` - Redo

**Custom Mappings (Leader = Space):**
- `Space w` - Save file
- `Space q` - Quit
- `Space x` - Save and quit
- `Space h` - Clear search highlight

**Split Navigation:**
- `Ctrl-h/j/k/l` - Move between splits

**For serious editing, consider using RubyMine via Remote Development instead.**

---

## Custom Functions & Aliases

### System Management

```bash
# Update all packages
update

# Clean up old packages
cleanup

# Show listening ports
ports

# Get public IP
myip
```

### Development Workflow

```bash
# Create directory and cd into it
mkcd mydir

# Extract any archive
extract archive.tar.gz

# Quick Rails project setup
rails-new projectname

# Start Rails tmux session
tmux-rails projectname

# Kill process on port
killport 3000
```

---

## Quick Reference Card

### Most Used Commands

```bash
# Navigation
ll                      # List files (detailed)
z projectname           # Jump to project directory
mkcd dirname            # Create and enter directory

# Version Management
asdf install ruby 3.3.0
asdf global ruby 3.3.0

# Git
gs                      # Status
ga .                    # Stage all
gcm "message"           # Commit
gp                      # Push
lg                      # Lazygit UI

# Rails
rs                      # Start server
rc                      # Rails console
rdm                     # Migrate database
be rspec                # Run tests

# Tmux
tmux new -s project     # New session
Ctrl-a + |              # Vertical split
Ctrl-a + d              # Detach

# Docker
dcu                     # Start containers
dcl                     # View logs
dcd                     # Stop containers

# System
btop                    # System monitor
ncdu                    # Disk usage
killport 3000           # Kill port
```

---

## Tips & Best Practices

### 1. Use tmux for Persistent Sessions
Always work in tmux so your sessions survive disconnects:
```bash
tmux new -s rails-dev
```

### 2. Use .tool-versions in Projects
Create `.tool-versions` in each project root:
```
ruby 3.3.0
nodejs 20.11.1
```

### 3. Leverage Tab Completion
Press Tab to auto-complete commands, files, and git branches.

### 4. Use Fuzzy Search
- `Ctrl-r` to search command history
- `Ctrl-t` to search files
- `z` to jump to directories

### 5. Use lazygit for Complex Git Operations
Instead of memorizing git commands, use `lg` for interactive git.

### 6. Create Project-Specific Tmuxinator Templates
For each major project, create a tmuxinator config:
```bash
tmuxinator new myproject
```

### 7. Use Docker Compose for Services
Don't install Postgres/Redis locally. Use Docker Compose.

---

## Troubleshooting

### Ruby/Node Version Not Switching

```bash
# Reshim after installing gems/packages
asdf reshim ruby
asdf reshim nodejs
```

### Port Already in Use

```bash
# Kill process on port
killport 3000
```

### Docker Permission Denied

```bash
# Add yourself to docker group (then log out/in)
sudo usermod -aG docker $USER
```

### Tmux Not Found

```bash
# Install tmux
sudo apt install tmux
```

### Git Asking for Password

```bash
# Setup SSH keys or use credential helper
gh auth login
```

---

## Learning Resources

- **Tmux**: `man tmux` or [tmux cheatsheet](https://tmuxcheatsheet.com/)
- **Vim**: Type `vimtutor` in terminal
- **Git**: `git help <command>`
- **asdf**: https://asdf-vm.com/guide/getting-started.html
- **Rails**: https://guides.rubyonrails.org/

---

**Last Updated:** 2026-02-02
**Environment Version:** 1.0

For quick start guide, see: `~/QUICK_START.md`
