# Ubuntu Rails Development Environment Setup

**Automated setup script for a complete Ruby on Rails development environment on Ubuntu.**

Installs and configures Ruby, Node.js, Rails, Docker, and modern CLI tools. This can be run on a brand new installation of Ubuntu Desktop or Ubuntu Server. 

------------------------
## Quick Start
------------------------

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
Logout and log back in to apply changes:
```bash
logout
```

### Step 3 (optional):
Lastly, run the verify script to verify the installation:
```bash
./verify.sh
```
------------------------
## What Gets Installed
------------------------
{{ADD CONTENT HERE}}

------------------------
## Alias Shortcuts
------------------------
{{ADD CONTENT HERE}}