# Setup Checklist

Use this checklist to track your progress through the installation and setup process.

---

## Pre-Installation

- [ ] Fresh Ubuntu Server LTS (22.04 or 24.04) installed
- [ ] Server has internet connection
- [ ] You have SSH access to the server
- [ ] User account has sudo privileges
- [ ] (Optional) SSH key authentication configured
- [ ] (Optional) Proxmox VM configured with recommended settings

---

## Installation

- [ ] Connected to server via SSH
- [ ] Updated system: `sudo apt update && sudo apt upgrade -y`
- [ ] Installed git: `sudo apt install -y git`
- [ ] Cloned repository: `git clone https://github.com/YOUR_USERNAME/rails-dev-environment.git`
- [ ] Changed to directory: `cd rails-dev-environment`
- [ ] Made setup script executable: `chmod +x setup.sh`
- [ ] Ran setup script: `./setup.sh`
- [ ] Setup completed without errors
- [ ] Restarted shell: `exec zsh` or logged out/in

---

## Verification

- [ ] Ran verification script: `./verify.sh`
- [ ] All checks passed (or only minor warnings)
- [ ] Shell changed to Zsh: `echo $SHELL` shows `/usr/bin/zsh`
- [ ] Oh My Zsh installed: `ls -la ~/.oh-my-zsh`
- [ ] Starship prompt visible (colorful prompt with icons)
- [ ] Aliases work: tried `ll`, `gs`, etc.

---

## Post-Installation Configuration

### Version Management
- [ ] Installed Ruby: `asdf install ruby 3.3.0`
- [ ] Set Ruby global: `asdf global ruby 3.3.0`
- [ ] Verified Ruby: `ruby -v` shows 3.3.0
- [ ] Installed Node.js: `asdf install nodejs 20.11.1`
- [ ] Set Node global: `asdf global nodejs 20.11.1`
- [ ] Verified Node: `node -v` shows v20.11.1
- [ ] Installed Rails: `gem install rails`
- [ ] Verified Rails: `rails -v`

### Git Configuration
- [ ] Updated Git user name: `git config --global user.name "Your Name"`
- [ ] Updated Git email: `git config --global user.email "your@email.com"`
- [ ] Verified Git config: `git config --list`
- [ ] (Optional) Set up SSH keys for GitHub
- [ ] (Optional) Authenticated GitHub CLI: `gh auth login`

### Documentation
- [ ] Read quick start: `cat ~/QUICK_START.md`
- [ ] Bookmarked tools reference: `~/TOOLS_REFERENCE.md`
- [ ] Reviewed installation guide: `cat ~/rails-dev-environment/docs/INSTALLATION.md`

---

## Optional Configuration

### Global Gitignore
- [ ] Copied global gitignore: `cp ~/rails-dev-environment/dotfiles/.gitignore_global ~/.gitignore_global`
- [ ] Configured Git to use it: `git config --global core.excludesfile ~/.gitignore_global`

### Docker Group
- [ ] Verified docker group: `groups | grep docker`
- [ ] If not in group, logged out and back in
- [ ] Tested Docker: `docker run hello-world`

### Tmux Practice
- [ ] Started tmux session: `tmux new -s practice`
- [ ] Practiced split panes: `Ctrl-a + |` and `Ctrl-a + -`
- [ ] Practiced navigation: `Ctrl-a + h/j/k/l`
- [ ] Practiced detach: `Ctrl-a + d`
- [ ] Reattached: `tmux attach -t practice`
- [ ] Killed session: `tmux kill-session -t practice`

---

## First Rails Project

### Project Creation
- [ ] Created projects directory: `mkdir -p ~/projects`
- [ ] Created Rails app: `rails-new my-first-app` or manually
- [ ] Changed to project: `cd ~/projects/my-first-app`
- [ ] Verified .tool-versions exists: `cat .tool-versions`

### Database Setup
- [ ] Copied docker-compose: `cp ~/rails-dev-environment/examples/docker-compose.yml .`
- [ ] Started services: `docker compose up -d`
- [ ] Waited for services: `sleep 10`
- [ ] Updated `config/database.yml`
- [ ] Created database: `rails db:create`
- [ ] Ran migrations: `rails db:migrate`

### Development Server
- [ ] Started Rails server: `rs`
- [ ] Accessed from browser: `http://server-ip:3000`
- [ ] Saw Rails welcome page
- [ ] Stopped server: `Ctrl-C`

### Tmux Session
- [ ] Started tmux session: `tmux new -s my-first-app`
- [ ] Split panes for server and console
- [ ] Started server in one pane: `rs`
- [ ] Opened console in another: `rc`
- [ ] Tested detach/attach workflow

---

## RubyMine Remote Development

### On Windows
- [ ] Downloaded JetBrains Gateway
- [ ] Installed Gateway
- [ ] Launched Gateway application

### Connection
- [ ] Added new SSH connection
- [ ] Entered server details (IP, username)
- [ ] Tested connection
- [ ] Selected project directory
- [ ] Clicked "Download IDE and Connect"
- [ ] Waited for backend installation (2-3 minutes)
- [ ] RubyMine opened successfully

### Testing
- [ ] Terminal in RubyMine connects to server
- [ ] Can browse files in project
- [ ] Can edit files
- [ ] Can run Rails commands in terminal
- [ ] Can access Rails server from Windows browser

---

## Learning and Customization

### Learn the Tools
- [ ] Reviewed aliases: `alias | grep "^[a-z]"`
- [ ] Tried fuzzy search: `Ctrl-r` for history
- [ ] Tried file search: `Ctrl-t`
- [ ] Used lazygit: `lg`
- [ ] Explored btop: `btop`
- [ ] Used zoxide: `z` to jump directories

### Customize
- [ ] Reviewed ~/.zshrc: `vim ~/.zshrc`
- [ ] Added personal aliases
- [ ] Reviewed ~/.tmux.conf: `vim ~/.tmux.conf`
- [ ] Reviewed ~/.gitconfig: `vim ~/.gitconfig`
- [ ] Reloaded configs: `source ~/.zshrc`

### Documentation
- [ ] Created personal notes file
- [ ] Bookmarked commonly used commands
- [ ] Set up project-specific .tool-versions files

---

## Advanced Setup (Optional)

### Tmuxinator
- [ ] Created custom tmuxinator template: `tmuxinator new myproject`
- [ ] Tested template: `tmuxinator start myproject`

### Additional asdf Plugins
- [ ] Added Python: `asdf plugin add python`
- [ ] Added Postgres: `asdf plugin add postgres`
- [ ] Added Redis: `asdf plugin add redis`

### Additional Gems
- [ ] Installed rubocop: `gem install rubocop`
- [ ] Installed solargraph: `gem install solargraph`
- [ ] Installed pry: `gem install pry`

### Environment Templates
- [ ] Created project .env from template
- [ ] Set up project-specific docker-compose.yml
- [ ] Configured project-specific settings

---

## Backup and Maintenance

### Create Backups
- [ ] Backed up dotfiles to personal repo
- [ ] Documented custom configurations
- [ ] Saved SSH keys securely

### Test Workflow
- [ ] Created test branch in project
- [ ] Made changes and committed
- [ ] Pushed to GitHub
- [ ] Practiced git workflow with aliases

### Verify Persistency
- [ ] Created tmux session with work
- [ ] Logged out of SSH
- [ ] Logged back in
- [ ] Reattached to tmux: `tmux attach`
- [ ] Confirmed work is still there

---

## Production Readiness

### Security
- [ ] Changed default passwords
- [ ] Set up firewall rules if needed
- [ ] Configured SSH key-only authentication (optional)
- [ ] Removed unnecessary services

### Optimization
- [ ] Reviewed resource usage: `btop`
- [ ] Cleaned up Docker: `docker system prune`
- [ ] Verified swap is disabled: `swapon --show` (should be empty)

### Monitoring
- [ ] Set up project monitoring
- [ ] Configured log rotation
- [ ] Documented server specs and configuration

---

## Final Checks

- [ ] All dotfiles in place and working
- [ ] All tools accessible and tested
- [ ] Rails project created and running
- [ ] RubyMine connection working
- [ ] Documentation reviewed
- [ ] Comfortable with workflow
- [ ] Ready to develop!

---

## Resources

- Quick Start: `~/QUICK_START.md`
- Tools Reference: `~/TOOLS_REFERENCE.md`
- Troubleshooting: `~/rails-dev-environment/docs/TROUBLESHOOTING.md`
- Installation Guide: `~/rails-dev-environment/docs/INSTALLATION.md`

---

## Notes Section

Use this space for personal notes, customizations, or issues encountered:

```
Personal Notes:
-
-
-

Customizations Made:
-
-
-

Issues Encountered (and how solved):
-
-
-
```

---

**Congratulations on completing the setup! You're ready to build amazing Rails applications! 🎉**
