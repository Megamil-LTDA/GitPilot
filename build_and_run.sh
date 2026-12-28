#!/bin/bash

# GitPilot - Build and Run Script
# Run this script to build and launch GitPilot independently from Xcode

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_NAME="GitPilot"
BUILD_DIR="${SCRIPT_DIR}/build"
APP_PATH="${BUILD_DIR}/Build/Products/Release/${PROJECT_NAME}.app"

echo "🛫 Building GitPilot..."

# Clean up macOS metadata that can cause code signing issues
echo "🧹 Cleaning macOS metadata..."
find "${SCRIPT_DIR}" -name ".DS_Store" -delete 2>/dev/null || true
xattr -cr "${SCRIPT_DIR}" 2>/dev/null || true

# Clean and create build directory
if [ -d "${BUILD_DIR}" ]; then
    echo "🗑️  Removing old build..."
    rm -rf "${BUILD_DIR}"
fi
mkdir -p "${BUILD_DIR}"

# Local runs sign ad hoc. The project team (SM9663NBQ5) has no Mac Development
# certificate with a private key on this machine, so automatic signing fails.
echo "🔏 Signing locally (ad hoc)..."
xcodebuild \
    -project "${SCRIPT_DIR}/${PROJECT_NAME}.xcodeproj" \
    -scheme "${PROJECT_NAME}" \
    -configuration Release \
    -derivedDataPath "${BUILD_DIR}" \
    CODE_SIGN_STYLE=Manual \
    "CODE_SIGN_IDENTITY=-" \
    DEVELOPMENT_TEAM= \
    CODE_SIGNING_ALLOWED=YES \
    -quiet \
    build

if [ $? -eq 0 ]; then
    echo "✅ Build successful!"
    echo ""
    
    # Check if app is already running
    if pgrep -x "${PROJECT_NAME}" > /dev/null; then
        echo "⚠️  GitPilot is already running. Killing existing instance..."
        pkill -x "${PROJECT_NAME}" || true
        sleep 1
    fi
    
    echo "🚀 Launching GitPilot..."
    open "${APP_PATH}"
    
    echo ""
    echo "✅ GitPilot is now running in your menu bar!"
    echo "   Look for the ✈️ icon with a colored dot."
    echo ""
    echo "📁 App location: ${APP_PATH}"
    echo ""
    echo "💡 To install permanently:"
    echo "   cp -R \"${APP_PATH}\" /Applications/"
else
    echo "❌ Build failed!"
    exit 1
fi
