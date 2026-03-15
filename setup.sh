#!/bin/bash

# Worker Management App - Complete Setup Script
# Run this script to install Flutter and set up the project

set -e

echo "=========================================="
echo "Worker Management App - Setup"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running from correct directory
if [ ! -f "pubspec.yaml" ]; then
    echo -e "${RED}Error: Please run this script from the worker_management directory${NC}"
    echo "cd /Users/harshal.s/worker_management && ./setup.sh"
    exit 1
fi

# Step 1: Check/Install Flutter
echo ""
echo -e "${YELLOW}Step 1: Checking Flutter installation...${NC}"

if command -v flutter &> /dev/null; then
    echo -e "${GREEN}Flutter is already installed!${NC}"
    flutter --version
else
    echo "Flutter not found. Installing via Homebrew..."
    
    # Fix Homebrew permissions if needed
    if [ -d "/opt/homebrew" ]; then
        echo "Fixing Homebrew permissions..."
        sudo chown -R $(whoami) /opt/homebrew 2>/dev/null || true
        sudo chown -R $(whoami) ~/Library/Caches/Homebrew 2>/dev/null || true
    fi
    
    # Install Flutter
    brew install flutter
    
    # Add to PATH if not already there
    if ! grep -q "flutter" ~/.zshrc 2>/dev/null; then
        echo 'export PATH="$PATH:$(brew --prefix)/opt/flutter/bin"' >> ~/.zshrc
    fi
    
    # Source the profile
    export PATH="$PATH:$(brew --prefix)/opt/flutter/bin"
    
    echo -e "${GREEN}Flutter installed successfully!${NC}"
fi

# Step 2: Accept Android licenses
echo ""
echo -e "${YELLOW}Step 2: Accepting Android licenses...${NC}"
flutter doctor --android-licenses 2>/dev/null || echo "Skipping Android licenses (may need Android SDK)"

# Step 3: Get dependencies
echo ""
echo -e "${YELLOW}Step 3: Getting Flutter dependencies...${NC}"
flutter pub get

# Step 4: Create local.properties for Android
echo ""
echo -e "${YELLOW}Step 4: Setting up Android configuration...${NC}"

# Find Flutter SDK path
FLUTTER_SDK=$(dirname $(dirname $(which flutter)))

# Create local.properties
cat > android/local.properties << EOF
sdk.dir=$(echo $HOME)/Library/Android/sdk
flutter.sdk=${FLUTTER_SDK}
flutter.buildMode=debug
flutter.versionName=1.0.0
flutter.versionCode=1
EOF

echo "Created android/local.properties"

# Step 5: Run flutter doctor
echo ""
echo -e "${YELLOW}Step 5: Checking Flutter setup...${NC}"
flutter doctor

# Step 6: Instructions
echo ""
echo "=========================================="
echo -e "${GREEN}Setup Complete!${NC}"
echo "=========================================="
echo ""
echo "To run the app:"
echo ""
echo "  Web (Chrome):"
echo "    flutter run -d chrome"
echo ""
echo "  Android (requires emulator or device):"
echo "    flutter run -d android"
echo ""
echo "  List available devices:"
echo "    flutter devices"
echo ""
echo "=========================================="
