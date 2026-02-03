# Project Structure and Overview

This document provides a complete overview of the Rails Development Environment repository structure, file purposes, and how everything fits together.

---

## Directory Structure

```
rails-dev-environment/
│
├── setup.sh                        # Main orchestrator script
├── verify.sh                       # Installation verification script
├── LICENSE                         # MIT License
├── README.md                       # Main project documentation
├── CHANGELOG.md                    # Version history and changes
├── CONTRIBUTING.md                 # Contribution guidelines
├── .gitignore                      # Git ignore patterns
│
├── scripts/                        # Installation scripts
│   ├── install-docker.sh          # Docker & Docker Compose installation
│   ├── install-asdf.sh            # asdf version manager installation
│   ├── install-dev-tools.sh       # Modern CLI tools installation
│   ├── setup-dotfiles.sh          # Dotfiles deployment
│   └── setup-shell.sh             # Zsh and Oh My Zsh setup
│
├── dotfiles/                       # Configuration files
│   ├── .zshrc                     # Zsh configuration with aliases
│   ├── .tmux.conf                 # Tmux configuration
│   ├── .gitconfig                 # Git configuration
│   ├── .vimrc                     # Vim configuration
│   ├── .gitignore_global          # Global gitignore template
│   ├── starship.toml              # Starship prompt configuration
│   └── rails.yml                  # Tmuxinator Rails template
│
├── docs/                           # Documentation
│   ├── QUICK_START.md             # Quick start guide
│   ├── TOOLS_REFERENCE.md         # Complete tool reference
│   ├── INSTALLATION.md            # Detailed installation guide
│   └── TROUBLESHOOTING.md         # Common issues and solutions
│
└── examples/                       # Example configuration files
    ├── docker-compose.yml         # Docker Compose for Rails
    ├── .tool-versions             # asdf versions template
    └── .env.example               # Environment variables template
```

---

## File Purposes

### Root Level Files

#### `setup.sh`
**Purpose:** Main orchestrator script that runs all installation steps.

**What it does:**
- Updates system packages
- Installs essential build tools
- Calls all scripts in `scripts/` directory
- Disables swap (for 32GB RAM systems)
- Configures qemu-guest-agent (for Proxmox)
- Copies documentation to home directory
- Provides colored output and progress indication

**When to use:** Run once on fresh Ubuntu installation.

#### `verify.sh`
**Purpose:** Verification script to check if installation completed successfully.

**What it does:**
- Checks all installed commands are available
- Verifies services are running
- Confirms dotfiles are in place
- Checks system configuration
- Provides summary report

**When to use:** After running `setup.sh` to verify everything installed correctly.

#### `README.md`
**Purpose:** Main project documentation.

**Contains:**
- Feature overview
- Quick start instructions
- Installation guide
- Tool listing
- Customization instructions
- Proxmox optimization details
- Common command reference

**Audience:** Anyone evaluating or using this project.

#### `CHANGELOG.md`
**Purpose:** Version history and change tracking.

**Contains:**
- Release versions and dates
- Added features
- Bug fixes
- Breaking changes
- Migration guides

**Audience:** Users tracking updates and changes.

#### `CONTRIBUTING.md`
**Purpose:** Guide for contributors.

**Contains:**
- How to report bugs
- How to suggest features
- Pull request process
- Code style guidelines
- Testing instructions

**Audience:** Developers contributing to the project.

#### `LICENSE`
**Purpose:** MIT License for the project.

**Contains:** Legal terms for using, modifying, and distributing the code.

#### `.gitignore`
**Purpose:** Specifies files Git should ignore.

**Contains:** Backup files, system files, editor files, logs.

---

### Scripts Directory

#### `scripts/install-docker.sh`
**Purpose:** Install Docker and Docker Compose.

**What it does:**
- Adds Docker's GPG key
- Adds Docker repository
- Installs Docker Engine and Compose plugin
- Adds user to docker group
- Enables Docker service

**Dependencies:** curl, gnupg, lsb-release

#### `scripts/install-asdf.sh`
**Purpose:** Install asdf version manager.

**What it does:**
- Clones asdf repository
- Configures shell integration
- Adds plugins: ruby, nodejs, postgres, redis
- Sources asdf for current session

**Dependencies:** git

#### `scripts/install-dev-tools.sh`
**Purpose:** Install modern CLI tools.

**What it does:**
- Installs: eza, btop, lazygit, zoxide, starship, gh, tmuxinator
- Configures package repositories where needed
- Downloads and installs binary tools

**Dependencies:** curl, wget, tar

#### `scripts/setup-dotfiles.sh`
**Purpose:** Deploy dotfiles to user's home directory.

**What it does:**
- Backs up existing dotfiles
- Copies new dotfiles from `dotfiles/` directory
- Creates necessary directories
- Reminds user to update Git config

**Dependencies:** dotfiles directory must exist

#### `scripts/setup-shell.sh`
**Purpose:** Configure Zsh and Oh My Zsh.

**What it does:**
- Installs Oh My Zsh
- Installs plugins: zsh-autosuggestions, zsh-syntax-highlighting
- Changes default shell to Zsh

**Dependencies:** zsh, git

---

### Dotfiles Directory

#### `dotfiles/.zshrc`
**Purpose:** Zsh shell configuration.

**Contains:**
- Oh My Zsh configuration
- Plugin loading
- 50+ aliases for Git, Rails, Docker, system
- Custom functions (mkcd, extract, rails-new, etc.)
- asdf integration
- Starship prompt initialization
- Environment variables
- History settings

**Installed to:** `~/.zshrc`

#### `dotfiles/.tmux.conf`
**Purpose:** Tmux terminal multiplexer configuration.

**Contains:**
- Custom prefix (Ctrl-a)
- Key bindings for pane/window management
- Mouse support
- Status bar configuration
- Vi mode settings
- Visual customization

**Installed to:** `~/.tmux.conf`

#### `dotfiles/.gitconfig`
**Purpose:** Git version control configuration.

**Contains:**
- User information (needs updating)
- Color settings
- Aliases for common commands
- Diff/merge settings
- Default branch configuration

**Installed to:** `~/.gitconfig`

#### `dotfiles/.vimrc`
**Purpose:** Vim text editor configuration.

**Contains:**
- Basic settings (line numbers, syntax highlighting)
- Key mappings (leader key, navigation)
- File type settings for Ruby, JS, etc.
- Status line configuration
- Auto commands

**Installed to:** `~/.vimrc`

#### `dotfiles/.gitignore_global`
**Purpose:** Global Git ignore patterns.

**Contains:**
- OS files (.DS_Store, Thumbs.db)
- Editor files (.vscode, .idea)
- Language artifacts (node_modules, __pycache__)
- Environment files (.env)
- Temporary files

**Installed to:** `~/.gitignore_global` (optional, user must configure Git to use it)

#### `dotfiles/starship.toml`
**Purpose:** Starship prompt configuration.

**Contains:**
- Prompt format
- Git status indicators
- Language version displays (Ruby, Node)
- Docker context
- Custom symbols and colors

**Installed to:** `~/.config/starship.toml`

#### `dotfiles/rails.yml`
**Purpose:** Tmuxinator template for Rails projects.

**Contains:**
- Multi-window layout for Rails development
- Panes for editor, server, console, logs, git
- Auto-start commands

**Installed to:** `~/.config/tmuxinator/rails.yml`

---

### Documentation Directory

#### `docs/QUICK_START.md`
**Purpose:** Get users coding quickly.

**Contains:**
- First steps after installation
- Creating first Rails project
- Essential daily commands
- Tmux quick reference
- Common workflows
- Keyboard shortcuts

**Installed to:** `~/QUICK_START.md` (user's home)

**Audience:** New users wanting to start immediately.

#### `docs/TOOLS_REFERENCE.md`
**Purpose:** Comprehensive tool documentation.

**Contains:**
- Detailed documentation for every installed tool
- Command references
- Usage examples
- Tips and best practices
- Configuration details

**Installed to:** `~/TOOLS_REFERENCE.md` (user's home)

**Audience:** Users wanting to master the tools.

#### `docs/INSTALLATION.md`
**Purpose:** Step-by-step installation guide.

**Contains:**
- Prerequisites
- Initial server setup
- Installation process
- Post-installation steps
- Verification
- RubyMine setup
- Creating first project

**Audience:** Users installing for the first time.

#### `docs/TROUBLESHOOTING.md`
**Purpose:** Solve common problems.

**Contains:**
- Installation issues
- Shell and terminal problems
- Version manager issues
- Docker problems
- Rails issues
- Git issues
- Network problems
- Performance issues

**Audience:** Users experiencing problems.

---

### Examples Directory

#### `examples/docker-compose.yml`
**Purpose:** Template for Rails project Docker services.

**Contains:**
- PostgreSQL configuration
- Redis configuration
- Mailcatcher for development emails
- Volume definitions
- Usage instructions

**Use:** Copy to Rails project root and customize.

#### `examples/.tool-versions`
**Purpose:** Template for asdf version file.

**Contains:**
- Ruby version
- Node.js version
- Comments explaining usage

**Use:** Copy to project root and customize versions.

#### `examples/.env.example`
**Purpose:** Template for environment variables.

**Contains:**
- Database credentials
- Redis URL
- API keys placeholders
- Mail configuration
- Comments and usage notes

**Use:** Copy to project root as `.env` and fill in real values.

---

## Workflow and File Interactions

### Installation Flow

```
User runs: ./setup.sh
    ↓
setup.sh updates system packages
    ↓
setup.sh calls scripts/install-docker.sh
    → Installs Docker
    ↓
setup.sh calls scripts/install-asdf.sh
    → Installs asdf + plugins
    ↓
setup.sh calls scripts/install-dev-tools.sh
    → Installs eza, bat, lazygit, etc.
    ↓
setup.sh calls scripts/setup-dotfiles.sh
    → Copies dotfiles/* to ~/
    ↓
setup.sh calls scripts/setup-shell.sh
    → Installs Oh My Zsh, plugins
    ↓
setup.sh copies docs/* to ~/
    → QUICK_START.md, TOOLS_REFERENCE.md
    ↓
Setup complete!
```

### User Workflow

```
User SSHs into server
    ↓
Zsh loads (~/.zshrc)
    → Sources asdf
    → Loads aliases
    → Initializes starship prompt
    ↓
User starts tmux (using .tmux.conf)
    ↓
User creates Rails project
    → Copies docker-compose.yml from examples/
    → Copies .tool-versions from examples/
    → Copies .env.example as .env
    ↓
User runs: docker compose up -d
    → Starts PostgreSQL, Redis
    ↓
User runs: rs (alias for rails server)
    ↓
User develops in RubyMine via JetBrains Gateway
```

---

## Key Design Decisions

### Why Separate Scripts?
- **Modularity:** Each script can be run independently
- **Debugging:** Easy to identify which step failed
- **Customization:** Users can skip scripts they don't need
- **Maintenance:** Easier to update individual components

### Why Dotfiles in Separate Directory?
- **Organization:** Clear separation of configs from code
- **Reusability:** Users can fork and customize just dotfiles
- **Backup:** Easy to backup/restore just configuration

### Why Install Docs to Home Directory?
- **Accessibility:** Users can access docs without navigating to repo
- **Convenience:** `cat ~/QUICK_START.md` from anywhere
- **Reference:** Always available even if repo is deleted

### Why Example Files?
- **Templates:** Starting point for common tasks
- **Best Practices:** Demonstrate recommended configurations
- **Learning:** Users can see working examples

---

## Customization Points

Users can customize at these levels:

1. **Before Installation:**
   - Modify scripts in `scripts/` directory
   - Edit dotfiles in `dotfiles/` directory
   - Adjust installation steps in `setup.sh`

2. **After Installation:**
   - Edit `~/.zshrc` for shell customization
   - Edit `~/.tmux.conf` for tmux preferences
   - Edit `~/.gitconfig` for git settings
   - Edit `~/.config/starship.toml` for prompt
   - Create custom tmuxinator templates

3. **Per Project:**
   - Use `.tool-versions` for version management
   - Use `docker-compose.yml` for services
   - Use `.env` for environment variables

---

## Maintenance

### Updating the Repository

When making changes:

1. Update relevant files
2. Update `CHANGELOG.md`
3. Update version in documentation if needed
4. Test on fresh Ubuntu installation
5. Update `README.md` if features change
6. Commit with clear message

### Adding New Tools

To add a new tool:

1. Create `scripts/install-newtool.sh`
2. Add call in `setup.sh`
3. Add aliases in `dotfiles/.zshrc` if needed
4. Document in `docs/TOOLS_REFERENCE.md`
5. Update `README.md` tool list
6. Update `verify.sh` to check for new tool

---

## Support and Help

- **Quick help:** `~/QUICK_START.md`
- **Tool reference:** `~/TOOLS_REFERENCE.md`
- **Troubleshooting:** `docs/TROUBLESHOOTING.md`
- **Contributing:** `CONTRIBUTING.md`
- **GitHub issues:** Report bugs and request features

---

**This automated setup represents hundreds of hours of Rails development experience distilled into a reproducible, efficient workflow.**
