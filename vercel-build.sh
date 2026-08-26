#!/bin/bash
set -e

echo "=== Starting Flutter Web Build for Vercel ==="

# Check if flutter is available, if not clone stable branch
if ! command -v flutter &> /dev/null; then
  echo "Flutter not found in environment. Installing Flutter SDK (stable channel)..."
  git clone https://github.com/flutter/flutter.git --depth 1 -b stable _flutter_sdk
  export PATH="$PATH:$PWD/_flutter_sdk/bin"
fi

echo "Flutter version:"
flutter --version

echo "Resolving dependencies..."
flutter pub get

echo "Building release bundle for Web..."
flutter build web --release

echo "=== Flutter Web Build Completed Successfully ==="
