#!/bin/bash

# Configuration
WORKSPACE="reCast2/reCast2.xcworkspace"
SCHEME="reCast2"
BUNDLE_ID="com.neil.reCast2"

# Get Device ID from argument or environment
DEVICE_ID=$1

if [ -z "$DEVICE_ID" ]; then
    echo "Usage: ./deploy_to_device.sh <DEVICE_ID>"
    echo "Available devices:"
    # This assumes list_devices output format or just use xcrun
    xcrun devicectl list devices
    exit 1
fi

echo "🚀 Starting deployment to device: $DEVICE_ID"

# 1. Build
echo "🏗️ Building..."
xcodebuild -workspace "$WORKSPACE" \
           -scheme "$SCHEME" \
           -destination "id=$DEVICE_ID" \
           -configuration Debug \
           -allowProvisioningUpdates \
           build

if [ $? -ne 0 ]; then
    echo "❌ Build failed"
    exit 1
fi

# 2. Find App Path
echo "🔍 Locating app bundle..."
APP_PATH=$(find ~/Library/Developer/Xcode/DerivedData -name "reCast2.app" -type d -path "*/Build/Products/Debug-iphoneos/*" | head -n 1)

if [ -z "$APP_PATH" ]; then
    echo "❌ Could not find built app bundle"
    exit 1
fi
echo "📍 Found app at: $APP_PATH"

# 3. Install
echo "📲 Installing..."
xcrun devicectl device install app --device "$DEVICE_ID" "$APP_PATH"

if [ $? -ne 0 ]; then
    echo "❌ Installation failed"
    exit 1
fi

# 4. Launch
echo "🏃 Launching..."
xcrun devicectl device process launch --device "$DEVICE_ID" "$BUNDLE_ID"

echo "✅ Done!"
