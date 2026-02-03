# Path to oh-my-zsh installation
export ZSH="$HOME/.oh-my-zsh"

# Theme
ZSH_THEME="robbyrussell"

# Plugins
plugins=(
    git
    docker
    docker-compose
    rails
    ruby
    bundler
    asdf
    zsh-autosuggestions
    zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# ============================================================================
# ASDF VERSION MANAGER
# ============================================================================
. $HOME/.asdf/asdf.sh
. $HOME/.asdf/completions/asdf.bash

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================
export EDITOR='vim'
export VISUAL='vim'
export PAGER='less'

# History settings
export HISTSIZE=10000
export SAVEHIST=10000
export HISTFILE=~/.zsh_history
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt SHARE_HISTORY

# ============================================================================
# ALIASES - GENERAL
# ============================================================================
alias ll='eza -alh --git --icons'
alias ls='eza --icons'
alias la='eza -a --icons'
alias lt='eza --tree --level=2 --icons'
alias cat='batcat'
alias top='btop'
alias du='ncdu'
alias grep='rg'

# ============================================================================
# ALIASES - GIT
# ============================================================================
alias g='git'
alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gcm='git commit -m'
alias gp='git push'
alias gpl='git pull'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gb='git branch'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate --all'
alias glog='git log --oneline --graph --decorate'
alias gst='git stash'
alias gstp='git stash pop'
alias lg='lazygit'

# ============================================================================
# ALIASES - RAILS & RUBY
# ============================================================================
alias be='bundle exec'
alias bi='bundle install'
alias bu='bundle update'
alias rc='rails console'
alias rs='rails server -b 0.0.0.0'
alias rr='rails routes'
alias rdm='rails db:migrate'
alias rdr='rails db:rollback'
alias rds='rails db:seed'
alias rdrs='rails db:reset'
alias rdt='RAILS_ENV=test rails db:migrate'
alias rt='rails test'
alias migrate='rails db:migrate && RAILS_ENV=test rails db:migrate'

# ============================================================================
# ALIASES - DOCKER
# ============================================================================
alias d='docker'
alias dc='docker compose'
alias dcu='docker compose up'
alias dcd='docker compose down'
alias dcr='docker compose restart'
alias dcl='docker compose logs -f'
alias dps='docker ps'
alias dpsa='docker ps -a'
alias di='docker images'
alias drm='docker rm'
alias drmi='docker rmi'
alias dexec='docker exec -it'

# ============================================================================
# ALIASES - TMUX
# ============================================================================
alias ta='tmux attach -t'
alias tad='tmux attach -d -t'
alias ts='tmux new-session -s'
alias tl='tmux list-sessions'
alias tk='tmux kill-session -t'
alias mux='tmuxinator'

# ============================================================================
# ALIASES - SYSTEM
# ============================================================================
alias update='sudo apt update && sudo apt upgrade -y'
alias cleanup='sudo apt autoremove -y && sudo apt autoclean'
alias ports='sudo netstat -tulanp'
alias myip='curl -s https://ipinfo.io/ip'
alias diskspace='df -h'
alias meminfo='free -h'

# ============================================================================
# FUNCTIONS
# ============================================================================

# Create directory and cd into it
mkcd() {
    mkdir -p "$1" && cd "$1"
}

# Extract any archive
extract() {
    if [ -f $1 ] ; then
        case $1 in
            *.tar.bz2)   tar xjf $1     ;;
            *.tar.gz)    tar xzf $1     ;;
            *.bz2)       bunzip2 $1     ;;
            *.rar)       unrar e $1     ;;
            *.gz)        gunzip $1      ;;
            *.tar)       tar xf $1      ;;
            *.tbz2)      tar xjf $1     ;;
            *.tgz)       tar xzf $1     ;;
            *.zip)       unzip $1       ;;
            *.Z)         uncompress $1  ;;
            *.7z)        7z x $1        ;;
            *)           echo "'$1' cannot be extracted via extract()" ;;
        esac
    else
        echo "'$1' is not a valid file"
    fi
}

# Quick Rails project setup
rails-new() {
    if [ -z "$1" ]; then
        echo "Usage: rails-new <project-name>"
        return 1
    fi
    
    rails new "$1" --database=postgresql --skip-test
    cd "$1"
    git init
    git add .
    git commit -m "Initial commit"
    echo "Rails project '$1' created!"
}

# Quick tmux Rails session
tmux-rails() {
    if [ -z "$1" ]; then
        echo "Usage: tmux-rails <project-name>"
        return 1
    fi
    
    tmuxinator start rails name="$1"
}

# Find and kill process on port
killport() {
    if [ -z "$1" ]; then
        echo "Usage: killport <port-number>"
        return 1
    fi
    
    lsof -ti:$1 | xargs kill -9
    echo "Killed process on port $1"
}

# ============================================================================
# FZF CONFIGURATION
# ============================================================================
if [ -f ~/.fzf.zsh ]; then
    source ~/.fzf.zsh
fi

# Use fd for fzf if available
if command -v fd &> /dev/null; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi

# ============================================================================
# ZOXIDE (SMART CD)
# ============================================================================
if command -v zoxide &> /dev/null; then
    eval "$(zoxide init zsh)"
    alias cd='z'
fi

# ============================================================================
# STARSHIP PROMPT
# ============================================================================
if command -v starship &> /dev/null; then
    eval "$(starship init zsh)"
fi

# ============================================================================
# WELCOME MESSAGE
# ============================================================================
if [ -f ~/QUICK_START.md ]; then
    echo "💎 Rails Dev Environment Ready!"
    echo "📖 Quick reference: cat ~/QUICK_START.md"
    echo "📚 Full docs: cat ~/TOOLS_REFERENCE.md"
    echo ""
fi
