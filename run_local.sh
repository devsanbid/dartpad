#!/usr/bin/env bash

# Exit on error
set -e

echo "Starting DartPad locally..."

# Set FLUTTER_ROOT so the Dart server can find the Flutter SDK
export FLUTTER_ROOT=$(dirname $(dirname $(readlink -f $(which flutter))))
echo "FLUTTER_ROOT is set to $FLUTTER_ROOT"

# Try to free port 8081 just in case a previous backend is still running
fuser -k 8081/tcp 2>/dev/null || true

# Start the backend (dart_services) in the background
echo "Starting backend (dart_services) on port 8081..."
cd pkgs/dart_services
dart bin/server.dart --port 8081 &
BACKEND_PID=$!

# Go back to the root directory
cd ../..

# Trap Ctrl+C (SIGINT/SIGTERM) to gracefully kill the background backend process when exiting
trap "echo -e '\nStopping backend (PID: $BACKEND_PID)...'; kill $BACKEND_PID; exit" SIGINT SIGTERM

# Wait a few seconds to let the backend start up
sleep 3

# Start the frontend (dartpad_ui) in the foreground by serving the pre-built web directory
echo "Starting frontend (dartpad_ui) on port 8888..."
cd pkgs/dartpad_ui

# Ensure the app is built
if [ ! -d "build/web" ]; then
    echo "Web build not found, building now..."
    flutter build web --no-tree-shake-icons
fi

echo "Frontend is running at: http://localhost:8888/?channel=localhost"
cd build/web && python3 -m http.server 8888
