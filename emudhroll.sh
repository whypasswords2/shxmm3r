#!/bin/bash

# Auto-detect if curl needs -k (for older shims with expired certs)
if curl -sLo /dev/null https://github.com 2>/dev/null; then
    CURL_CMD="curl"
else
    CURL_CMD="curl -k"
fi

# Choose writable working directory (/tmp on shim, $HOME on Ubuntu)
if grep -q "Chrom" /etc/lsb-release 2>/dev/null; then
    WORK_DIR="/tmp"
else
    WORK_DIR="$HOME"
fi

INSTALL_DIR="${WORK_DIR}/Emudhroll-main"
REPO_ARCHIVE="https://github.com/SPIRAME/Emudhroll/archive/refs/heads/main.zip"

echo "Downloading Emudhroll..."
rm -rf "$INSTALL_DIR"
if ! $CURL_CMD -fL "$REPO_ARCHIVE" | tar -xz -C "$WORK_DIR"; then
    echo "Error: Failed to download or extract Emudhroll. Check Wi-Fi."
    exit 1
fi
 
cd "$INSTALL_DIR" || exit 1

# Environment check: Ubuntu (has python3 + ensurepip) vs. ChromeOS Shim
if command -v python3 >/dev/null 2>&1 && python3 -c "import ensurepip" >/dev/null 2>&1; then
    echo "Setting up Python virtual environment..."
    python3 -m venv venv
    ./venv/bin/pip install -q --upgrade pip
    ./venv/bin/pip install -q -r requirements.txt
    echo "Starting Emudhroll..."
    ./venv/bin/python main.py "$@"
else
    # Shim fallback: fetch portable Python into /tmp
    if [ ! -x "/tmp/python/bin/python3" ]; then
        echo "Downloading portable Python for shim..."
        $CURL_CMD -fL "https://github.com/astral-sh/python-build-standalone/releases/download/20260602/cpython-3.13.13+20260602-x86_64-unknown-linux-gnu-install_only.tar.gz" | tar -xz -C /tmp || {
            echo "Error: Failed to download portable Python."
            exit 1
        }
    fi
    echo "Installing dependencies..."
    /tmp/python/bin/pip3 install -q -r requirements.txt
    echo "Starting Emudhroll..."
    /tmp/python/bin/python3 main.py "$@"
fi
