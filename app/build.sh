#!/bin/bash
# Exit immediately if a command exits with a non-zero status
set -e

echo "Downloading Flutter SDK..."
# Shallow clone the stable channel for faster builds
git clone https://github.com/flutter/flutter.git -b stable --depth 1

echo "Configuring Flutter path..."
export PATH="$PATH:`pwd`/flutter/bin"

echo "Pre-caching Flutter web artifacts..."
flutter precache --web

echo "Running flutter build web..."
flutter build web --release

echo "Build successful! Vercel will deploy the app/build/web directory."
