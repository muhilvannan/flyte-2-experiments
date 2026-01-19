#!/bin/bash
# Flyte Dependencies Installation Script
# ======================================
# Installs required tools for running Flyte locally

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}Flyte Dependencies Installer${NC}"
echo "=============================="
echo ""

# Detect OS
OS="$(uname -s)"
ARCH="$(uname -m)"

echo -e "${BLUE}Detected: ${OS} ${ARCH}${NC}"
echo ""

# Check if running on macOS or Linux
if [[ "$OS" != "Darwin" && "$OS" != "Linux" ]]; then
    echo -e "${RED}Unsupported OS: $OS${NC}"
    echo "This script supports macOS and Linux only."
    exit 1
fi

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to install on macOS
install_macos() {
    if ! command_exists brew; then
        echo -e "${YELLOW}Homebrew not found. Installing...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi

    echo -e "${BLUE}Installing dependencies via Homebrew...${NC}"

    # Docker
    if ! command_exists docker; then
        echo -e "${YELLOW}Installing Docker Desktop...${NC}"
        brew install --cask docker
        echo -e "${GREEN}Docker installed. Please start Docker Desktop.${NC}"
    else
        echo -e "${GREEN}Docker: ✓ already installed${NC}"
    fi

    # kubectl
    if ! command_exists kubectl; then
        echo -e "${YELLOW}Installing kubectl...${NC}"
        brew install kubectl
    else
        echo -e "${GREEN}kubectl: ✓ already installed${NC}"
    fi

    # Kind
    if ! command_exists kind; then
        echo -e "${YELLOW}Installing Kind...${NC}"
        brew install kind
    else
        echo -e "${GREEN}Kind: ✓ already installed${NC}"
    fi

    # Python & pip
    if ! command_exists python3; then
        echo -e "${YELLOW}Installing Python 3...${NC}"
        brew install python@3.11
    else
        echo -e "${GREEN}Python3: ✓ already installed${NC}"
    fi
}

# Function to install on Linux
install_linux() {
    echo -e "${BLUE}Installing dependencies...${NC}"

    # Detect package manager
    if command_exists apt-get; then
        PKG_MANAGER="apt-get"
        INSTALL_CMD="sudo apt-get install -y"
        UPDATE_CMD="sudo apt-get update"
    elif command_exists dnf; then
        PKG_MANAGER="dnf"
        INSTALL_CMD="sudo dnf install -y"
        UPDATE_CMD="sudo dnf check-update || true"
    elif command_exists yum; then
        PKG_MANAGER="yum"
        INSTALL_CMD="sudo yum install -y"
        UPDATE_CMD="sudo yum check-update || true"
    else
        echo -e "${RED}No supported package manager found (apt, dnf, yum)${NC}"
        exit 1
    fi

    $UPDATE_CMD

    # Docker
    if ! command_exists docker; then
        echo -e "${YELLOW}Installing Docker...${NC}"
        curl -fsSL https://get.docker.com | sh
        sudo usermod -aG docker $USER
        echo -e "${YELLOW}NOTE: You may need to log out and back in for Docker group to take effect${NC}"
    else
        echo -e "${GREEN}Docker: ✓ already installed${NC}"
    fi

    # kubectl
    if ! command_exists kubectl; then
        echo -e "${YELLOW}Installing kubectl...${NC}"
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        chmod +x kubectl
        sudo mv kubectl /usr/local/bin/
    else
        echo -e "${GREEN}kubectl: ✓ already installed${NC}"
    fi

    # Kind
    if ! command_exists kind; then
        echo -e "${YELLOW}Installing Kind...${NC}"
        curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-amd64
        chmod +x ./kind
        sudo mv ./kind /usr/local/bin/kind
    else
        echo -e "${GREEN}Kind: ✓ already installed${NC}"
    fi

    # Python
    if ! command_exists python3; then
        echo -e "${YELLOW}Installing Python 3...${NC}"
        $INSTALL_CMD python3 python3-pip
    else
        echo -e "${GREEN}Python3: ✓ already installed${NC}"
    fi
}

# Install flytectl
install_flytectl() {
    if ! command_exists flytectl; then
        echo -e "${YELLOW}Installing flytectl...${NC}"
        curl -sL https://raw.githubusercontent.com/flyteorg/flyte/master/flytectl/install.sh | bash
        echo -e "${GREEN}flytectl installed to ./bin/flytectl${NC}"
    else
        echo -e "${GREEN}flytectl: ✓ already installed${NC}"
    fi
}

# Install flytekit (Python SDK)
install_flytekit() {
    echo -e "${YELLOW}Installing flytekit...${NC}"
    pip3 install flytekit --upgrade
    echo -e "${GREEN}flytekit: ✓ installed${NC}"
}

# Main installation
case "$OS" in
    Darwin)
        install_macos
        ;;
    Linux)
        install_linux
        ;;
esac

install_flytectl
install_flytekit

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}All dependencies installed successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Next steps:"
echo "  1. Make sure Docker is running"
echo "  2. Run 'make all-docker' for Docker Compose setup"
echo "  3. Or run 'make all-kind' for Kubernetes setup"
echo ""
echo "Add flytectl to PATH:"
echo "  export PATH=\$PATH:$(pwd)/bin"
