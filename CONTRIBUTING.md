# Contributing to Rails Development Environment

First off, thank you for considering contributing to this project! 🎉

## How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check existing issues. When creating a bug report, include:

- **Descriptive title**
- **Steps to reproduce** the issue
- **Expected behavior** vs **actual behavior**
- **Environment details** (Ubuntu version, hardware specs, etc.)
- **Error messages** or logs if applicable

### Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion:

- Use a **clear and descriptive title**
- Provide a **detailed description** of the proposed enhancement
- Explain **why this enhancement would be useful**
- Include **examples** if applicable

### Pull Requests

1. **Fork the repository** and create your branch from `main`
2. **Test your changes** on a fresh Ubuntu installation if possible
3. **Update documentation** if you're adding/changing features
4. **Follow the existing code style**
5. **Write clear commit messages**

## Development Workflow

### Adding a New Tool

1. Create installation script in `scripts/`:
```bash
scripts/install-newtool.sh
```

2. Update main setup script (`setup.sh`):
```bash
# Add call to your script
if [ -f "$SCRIPT_DIR/scripts/install-newtool.sh" ]; then
    log_info "Installing New Tool..."
    bash "$SCRIPT_DIR/scripts/install-newtool.sh"
    log_success "New Tool installed"
fi
```

3. Add aliases/configuration to appropriate dotfiles:
```bash
dotfiles/.zshrc    # Shell aliases
dotfiles/.vimrc    # Vim configuration
# etc.
```

4. Document in `docs/TOOLS_REFERENCE.md`:
```markdown
## New Tool

Description of what it does.

### Basic Commands
\`\`\`bash
newtool command
\`\`\`
```

5. Update `README.md` if it's a major feature

### Testing Your Changes

Test on a clean Ubuntu installation:

```bash
# Spin up fresh Ubuntu VM
# Clone your fork
git clone https://github.com/YOUR_USERNAME/rails-dev-environment.git
cd rails-dev-environment

# Run setup
./setup.sh

# Verify everything works
exec zsh
# Test new features
```

## Code Style

### Shell Scripts

- Use bash for scripts
- Include `set -e` for error handling
- Add comments for complex operations
- Use descriptive variable names
- Follow existing formatting

Example:
```bash
#!/bin/bash
set -e

# Install New Tool
# This script installs and configures the new tool

# Check if already installed
if command -v newtool &> /dev/null; then
    echo "New Tool already installed"
    exit 0
fi

# Installation steps
echo "Installing New Tool..."
# ... installation commands ...

echo "New Tool installed successfully!"
```

### Dotfiles

- Organize sections with comments
- Group related aliases together
- Add inline comments for complex configurations

Example:
```bash
# ============================================================================
# NEW TOOL ALIASES
# ============================================================================

# Basic commands
alias nt='newtool'
alias ntl='newtool list'
```

### Documentation

- Use clear, concise language
- Include examples for commands
- Use proper markdown formatting
- Keep line length reasonable (80-100 chars)

## Project Structure

```
rails-dev-environment/
├── setup.sh              # Main orchestrator
├── scripts/              # Installation scripts
│   ├── install-*.sh     # Individual tool installers
│   └── setup-*.sh       # Configuration scripts
├── dotfiles/            # Configuration files
│   ├── .zshrc
│   ├── .tmux.conf
│   └── ...
├── docs/                # Documentation
│   ├── QUICK_START.md
│   └── TOOLS_REFERENCE.md
└── README.md            # Main documentation
```

## Commit Messages

Use clear, descriptive commit messages:

**Good:**
- ✅ "Add lazygit installation and configuration"
- ✅ "Fix tmux prefix key binding conflict"
- ✅ "Update documentation for asdf usage"

**Bad:**
- ❌ "Update files"
- ❌ "Fix bug"
- ❌ "Changes"

### Format

```
Short summary (50 chars or less)

More detailed explanation if needed. Wrap at 72 characters.
Explain what changes you made and why.

- Bullet points are okay too
- Use them for multiple related changes
```

## Versioning

This project doesn't use semantic versioning yet, but may in the future. For now:

- Document breaking changes in commit messages
- Update documentation when behavior changes
- Be mindful of backward compatibility

## Questions?

Feel free to:
- Open an issue for questions
- Reach out to maintainers
- Check existing issues/PRs for similar discussions

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

---

**Thank you for contributing! 🙏**
