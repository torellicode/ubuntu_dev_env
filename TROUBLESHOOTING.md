# Troubleshooting Guide

This guide covers common issues you might encounter and how to resolve them.

---

## Table of Contents

1. [Installation Issues](#installation-issues)
2. [Shell and Terminal Issues](#shell-and-terminal-issues)
3. [Version Manager Issues](#version-manager-issues)
4. [Docker Issues](#docker-issues)
5. [Rails Issues](#rails-issues)
6. [Git Issues](#git-issues)
7. [Network and Connectivity](#network-and-connectivity)
8. [Performance Issues](#performance-issues)

---

## Installation Issues

### Setup Script Fails

**Symptom:** `./setup.sh` exits with errors

**Solutions:**

1. **Check internet connection:**
   ```bash
   ping -c 3 google.com
   ```

2. **Run with more verbose output:**
   ```bash
   bash -x ./setup.sh
   ```

3. **Check for disk space:**
   ```bash
   df -h
   ```
   Need at least 10GB free during installation.

4. **Check for permission issues:**
   ```bash
   ls -la setup.sh
   # Should be executable: -rwxr-xr-x
   
   # If not:
   chmod +x setup.sh
   ```

5. **Run individual scripts to isolate the problem:**
   ```bash
   bash scripts/install-docker.sh
   bash scripts/install-asdf.sh
   # etc.
   ```

### "Command not found" After Installation

**Symptom:** Commands like `eza`, `bat`, `lazygit` not found

**Solutions:**

1. **Restart your shell:**
   ```bash
   exec zsh
   ```

2. **Check if tools are actually installed:**
   ```bash
   which eza
   which batcat
   dpkg -l | grep eza
   ```

3. **Re-run the relevant installation script:**
   ```bash
   bash scripts/install-dev-tools.sh
   ```

### Package Installation Fails

**Symptom:** `apt install` fails with errors

**Solutions:**

1. **Update package lists:**
   ```bash
   sudo apt update
   ```

2. **Fix broken packages:**
   ```bash
   sudo apt --fix-broken install
   ```

3. **Clear package cache:**
   ```bash
   sudo apt clean
   sudo apt update
   ```

4. **Check Ubuntu version:**
   ```bash
   lsb_release -a
   ```
   Should be Ubuntu 22.04 or 24.04 LTS.

---

## Shell and Terminal Issues

### Default Shell Not Changed to Zsh

**Symptom:** Still in bash after installation

**Solutions:**

1. **Change default shell:**
   ```bash
   chsh -s $(which zsh)
   ```

2. **Log out and back in:**
   ```bash
   exit
   # SSH back in
   ```

3. **Verify current shell:**
   ```bash
   echo $SHELL
   # Should output: /usr/bin/zsh or /bin/zsh
   ```

4. **Manually start zsh:**
   ```bash
   exec zsh
   ```

### Oh My Zsh Not Loading

**Symptom:** Plain prompt, no Oh My Zsh features

**Solutions:**

1. **Check if Oh My Zsh is installed:**
   ```bash
   ls -la ~/.oh-my-zsh
   ```

2. **Check .zshrc:**
   ```bash
   cat ~/.zshrc | grep ZSH=
   # Should see: export ZSH="$HOME/.oh-my-zsh"
   ```

3. **Reinstall Oh My Zsh:**
   ```bash
   rm -rf ~/.oh-my-zsh
   sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
   ```

4. **Restore custom .zshrc:**
   ```bash
   cp ~/rails-dev-environment/dotfiles/.zshrc ~/.zshrc
   source ~/.zshrc
   ```

### Aliases Not Working

**Symptom:** Typing `ll` or `gs` doesn't work

**Solutions:**

1. **Check if .zshrc is loaded:**
   ```bash
   echo $ZSH
   # Should output: /home/username/.oh-my-zsh
   ```

2. **Source .zshrc manually:**
   ```bash
   source ~/.zshrc
   ```

3. **Check for syntax errors:**
   ```bash
   zsh -n ~/.zshrc
   # No output = no syntax errors
   ```

4. **Verify aliases are defined:**
   ```bash
   alias | grep ll
   alias | grep gs
   ```

### Tmux Prefix Key Not Working

**Symptom:** `Ctrl-a` doesn't work in tmux

**Solutions:**

1. **Check if tmux config is loaded:**
   ```bash
   cat ~/.tmux.conf | grep "prefix C-a"
   ```

2. **Reload tmux config:**
   Inside tmux, press `Ctrl-a` then `r`
   
   Or manually:
   ```bash
   tmux source-file ~/.tmux.conf
   ```

3. **Start tmux fresh:**
   ```bash
   tmux kill-server
   tmux
   ```

4. **Verify prefix:**
   Inside tmux:
   ```bash
   tmux show-options -g | grep prefix
   ```

---

## Version Manager Issues

### asdf Commands Not Found

**Symptom:** `asdf: command not found`

**Solutions:**

1. **Source asdf in current session:**
   ```bash
   . $HOME/.asdf/asdf.sh
   ```

2. **Check if asdf is installed:**
   ```bash
   ls -la ~/.asdf
   ```

3. **Check if asdf is in .zshrc:**
   ```bash
   cat ~/.zshrc | grep asdf
   ```

4. **Reinstall asdf:**
   ```bash
   rm -rf ~/.asdf
   bash scripts/install-asdf.sh
   exec zsh
   ```

### Ruby/Node Installation Fails

**Symptom:** `asdf install ruby 3.3.0` fails

**Solutions:**

1. **Check build dependencies:**
   ```bash
   sudo apt install -y build-essential libssl-dev libreadline-dev zlib1g-dev
   ```

2. **Check disk space:**
   ```bash
   df -h
   ```

3. **Try verbose installation:**
   ```bash
   ASDF_RUBY_BUILD_VERSION=v20240xxx asdf install ruby 3.3.0 --verbose
   ```

4. **Check asdf plugin:**
   ```bash
   asdf plugin list
   # Should show: ruby
   
   # If not:
   asdf plugin add ruby
   ```

5. **Update asdf plugins:**
   ```bash
   asdf plugin update --all
   ```

### Ruby/Node Version Not Switching

**Symptom:** `ruby -v` shows wrong version

**Solutions:**

1. **Check .tool-versions exists:**
   ```bash
   cat .tool-versions
   ```

2. **Set global version:**
   ```bash
   asdf global ruby 3.3.0
   asdf global nodejs 20.11.1
   ```

3. **Reshim:**
   ```bash
   asdf reshim ruby
   asdf reshim nodejs
   ```

4. **Check current version:**
   ```bash
   asdf current ruby
   asdf current nodejs
   ```

5. **Which ruby is being used:**
   ```bash
   which ruby
   # Should be: /home/username/.asdf/shims/ruby
   ```

### Gems Not Found After Installation

**Symptom:** Installed gem commands not found

**Solutions:**

1. **Reshim after installing gems:**
   ```bash
   asdf reshim ruby
   ```

2. **Check gem installation location:**
   ```bash
   gem environment
   ```

3. **Install gems without sudo:**
   ```bash
   # NEVER use sudo with gem install when using asdf
   gem install rails
   ```

---

## Docker Issues

### Docker Permission Denied

**Symptom:** `permission denied while trying to connect to the Docker daemon socket`

**Solutions:**

1. **Add user to docker group:**
   ```bash
   sudo usermod -aG docker $USER
   ```

2. **Log out and back in:**
   ```bash
   exit
   # SSH back in
   ```

3. **Or refresh group membership:**
   ```bash
   newgrp docker
   ```

4. **Verify group membership:**
   ```bash
   groups
   # Should include: docker
   ```

### Docker Service Not Running

**Symptom:** `Cannot connect to the Docker daemon`

**Solutions:**

1. **Check Docker status:**
   ```bash
   systemctl status docker
   ```

2. **Start Docker:**
   ```bash
   sudo systemctl start docker
   ```

3. **Enable Docker to start on boot:**
   ```bash
   sudo systemctl enable docker
   ```

4. **Check Docker logs:**
   ```bash
   journalctl -u docker -f
   ```

### Docker Compose Command Not Found

**Symptom:** `docker compose: command not found`

**Solutions:**

1. **Check if Docker Compose plugin is installed:**
   ```bash
   docker compose version
   ```

2. **Reinstall Docker:**
   ```bash
   bash scripts/install-docker.sh
   ```

3. **Use older syntax (v1):**
   ```bash
   docker-compose --version
   ```

### Containers Won't Start

**Symptom:** `docker compose up` fails

**Solutions:**

1. **Check logs:**
   ```bash
   docker compose logs
   ```

2. **Check port conflicts:**
   ```bash
   sudo netstat -tulpn | grep 5432
   # If Postgres port is already in use
   ```

3. **Kill process on port:**
   ```bash
   killport 5432
   ```

4. **Remove and recreate containers:**
   ```bash
   docker compose down
   docker compose up -d
   ```

5. **Clean up and start fresh:**
   ```bash
   docker compose down -v
   docker system prune -a
   docker compose up -d
   ```

---

## Rails Issues

### Rails Server Won't Start

**Symptom:** `rails server` fails or hangs

**Solutions:**

1. **Check if port 3000 is already in use:**
   ```bash
   sudo netstat -tulpn | grep 3000
   ```

2. **Kill process on port 3000:**
   ```bash
   killport 3000
   ```

3. **Check for spring issues:**
   ```bash
   bin/spring stop
   ```

4. **Check bundler:**
   ```bash
   bundle install
   ```

5. **Check database connection:**
   ```bash
   rails db:migrate:status
   ```

### Can't Access Rails Server from Windows

**Symptom:** Browser can't connect to `http://server-ip:3000`

**Solutions:**

1. **Ensure server is bound to 0.0.0.0:**
   ```bash
   # Use the alias (already configured):
   rs
   
   # Or manually:
   rails server -b 0.0.0.0
   ```

2. **Check firewall:**
   ```bash
   sudo ufw status
   
   # If active, allow port 3000:
   sudo ufw allow 3000
   ```

3. **Check if Rails server is actually running:**
   ```bash
   ps aux | grep rails
   ```

4. **Check from server itself:**
   ```bash
   curl localhost:3000
   ```

### Database Connection Failed

**Symptom:** `PG::ConnectionBad` or similar errors

**Solutions:**

1. **Check if PostgreSQL is running:**
   ```bash
   docker compose ps
   # or if running locally:
   systemctl status postgresql
   ```

2. **Check database configuration:**
   ```bash
   cat config/database.yml
   ```

3. **Test database connection:**
   ```bash
   rails db:migrate:status
   ```

4. **Create database if needed:**
   ```bash
   rails db:create
   ```

5. **Check database credentials:**
   ```bash
   # Verify config/database.yml matches docker-compose.yml
   ```

### Bundle Install Fails

**Symptom:** `bundle install` errors

**Solutions:**

1. **Update bundler:**
   ```bash
   gem install bundler
   ```

2. **Clear bundler cache:**
   ```bash
   bundle clean --force
   rm -rf vendor/bundle
   bundle install
   ```

3. **Check for missing system libraries:**
   ```bash
   # For pg gem:
   sudo apt install libpq-dev
   
   # For nokogiri:
   sudo apt install libxml2-dev libxslt1-dev
   ```

---

## Git Issues

### Git Asks for Password on Every Push

**Symptom:** Git prompts for password repeatedly

**Solutions:**

1. **Use SSH instead of HTTPS:**
   ```bash
   git remote -v
   # If showing https://, change to SSH:
   git remote set-url origin git@github.com:username/repo.git
   ```

2. **Set up SSH keys on GitHub:**
   ```bash
   # Generate key if you haven't:
   ssh-keygen -t ed25519 -C "your_email@example.com"
   
   # Copy public key:
   cat ~/.ssh/id_ed25519.pub
   
   # Add to GitHub: github.com/settings/keys
   ```

3. **Use credential helper:**
   ```bash
   git config --global credential.helper cache
   # Or store permanently:
   git config --global credential.helper store
   ```

4. **Use GitHub CLI:**
   ```bash
   gh auth login
   ```

### Git Commands Not Working

**Symptom:** Git aliases like `gs`, `gp` don't work

**Solutions:**

1. **Source .zshrc:**
   ```bash
   source ~/.zshrc
   ```

2. **Check if aliases are defined:**
   ```bash
   alias | grep "^g"
   ```

3. **Use full git commands:**
   ```bash
   git status
   git push
   ```

---

## Network and Connectivity

### SSH Connection Keeps Dropping

**Symptom:** SSH session disconnects frequently

**Solutions:**

1. **Configure SSH keep-alive on client (Windows):**
   
   Edit or create `C:\Users\YourName\.ssh\config`:
   ```
   Host *
       ServerAliveInterval 60
       ServerAliveCountMax 3
   ```

2. **Configure SSH keep-alive on server:**
   ```bash
   sudo vim /etc/ssh/sshd_config
   ```
   
   Add or modify:
   ```
   ClientAliveInterval 60
   ClientAliveCountMax 3
   ```
   
   Restart SSH:
   ```bash
   sudo systemctl restart sshd
   ```

3. **Use tmux for persistent sessions:**
   ```bash
   tmux new -s work
   # Your work survives disconnects!
   ```

### Can't Reach External Services

**Symptom:** Can't install packages, clone repos, etc.

**Solutions:**

1. **Check DNS:**
   ```bash
   ping google.com
   ```

2. **Check internet connection:**
   ```bash
   curl https://google.com
   ```

3. **Check firewall:**
   ```bash
   sudo ufw status
   ```

---

## Performance Issues

### System Running Slow

**Symptom:** Everything is sluggish

**Solutions:**

1. **Check resource usage:**
   ```bash
   btop
   # or: htop
   ```

2. **Check disk space:**
   ```bash
   df -h
   ncdu /
   ```

3. **Check memory:**
   ```bash
   free -h
   ```

4. **Kill resource-heavy processes:**
   ```bash
   # Find process:
   ps aux | grep <process-name>
   
   # Kill it:
   kill -9 <PID>
   ```

5. **Clean up Docker:**
   ```bash
   docker system prune -a
   ```

6. **Clean up old logs:**
   ```bash
   sudo journalctl --vacuum-time=3d
   ```

### Proxmox VM Performance

**Symptom:** VM is slow despite good specs

**Solutions:**

1. **Check Qemu Guest Agent:**
   ```bash
   systemctl status qemu-guest-agent
   ```

2. **Verify Proxmox settings:**
   - CPU type should be "host"
   - Disk should be VirtIO with Write-back cache
   - Network should be VirtIO
   - IO thread enabled

3. **Check CPU steal time:**
   ```bash
   top
   # Look for %st (steal time) - should be near 0
   ```

---

## Getting More Help

### Check Logs

```bash
# System logs
journalctl -xe

# Docker logs
docker compose logs

# Rails logs
tail -f log/development.log

# Nginx/Apache logs (if using)
sudo tail -f /var/log/nginx/error.log
```

### Verify Installation

```bash
cd ~/rails-dev-environment
./verify.sh
```

### Reset to Clean State

If all else fails, you can start fresh:

```bash
# Back up your projects first!
cp -r ~/projects ~/projects.backup

# Remove installed dotfiles
rm ~/.zshrc ~/.tmux.conf ~/.gitconfig ~/.vimrc

# Re-run setup
cd ~/rails-dev-environment
./setup.sh
exec zsh
```

### Report an Issue

If you can't resolve the issue:

1. Check existing GitHub issues
2. Gather information:
   - Ubuntu version: `lsb_release -a`
   - Error messages
   - Steps to reproduce
3. Create a new GitHub issue with details

---

**Most issues can be resolved by:**
1. Restarting your shell: `exec zsh`
2. Re-sourcing config: `source ~/.zshrc`
3. Logging out and back in
4. Re-running the setup script: `./setup.sh`
