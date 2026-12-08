#!/bin/bash
# download_and_install_python.sh <path-to-python-3.12.5-ARCH.tar.gz>
#
# Installs a portable Python package built with "Python on Boards" step 2
# into /usr/local, on a Debian/Ubuntu board (needs apt).

set -e

ARCH=$(uname -m)
PYTHON_VERSION="3.12.5"
PACKAGE="$1"

if [ -z "$PACKAGE" ] || [ ! -f "$PACKAGE" ]; then
    echo "Usage: $0 <path-to-python-${PYTHON_VERSION}-${ARCH}.tar.gz>"
    exit 1
fi

echo "Detected architecture: ${ARCH}"

# An armhf package on an aarch64 board (or the reverse) fails later with a
# misleading "python3.12: No such file or directory"
case "$(basename "$PACKAGE")" in
    *"${ARCH}"*) ;;
    *) echo "ERROR: $(basename "$PACKAGE") is not built for ${ARCH}"; exit 1 ;;
esac

echo "Installing dependencies..."
sudo apt update
sudo apt install -y libssl-dev libsqlite3-dev libffi-dev \
    libbz2-dev liblzma-dev libreadline-dev zlib1g-dev \
    libncurses5-dev libgdbm-dev uuid-dev

echo "Extracting Python ${PYTHON_VERSION}..."
sudo tar xzf "$PACKAGE" -C /usr/local/

echo "Configuring..."
sudo ldconfig
sudo ln -sf /usr/local/bin/python3.12 /usr/local/bin/python3
sudo ln -sf /usr/local/bin/pip3.12 /usr/local/bin/pip3

grep -qs 'export PATH="/usr/local/bin:$PATH"' ~/.bashrc || \
    echo 'export PATH="/usr/local/bin:$PATH"' >> ~/.bashrc

echo "Verifying installation..."
/usr/local/bin/python3.12 --version
/usr/local/bin/pip3.12 --version

echo "Checking SSL and SQLite3..."
/usr/local/bin/python3.12 -c "import ssl; print('SSL Version:', ssl.OPENSSL_VERSION)"
/usr/local/bin/python3.12 -c "import sqlite3; print('SQLite3 Version:', sqlite3.sqlite_version)"

# Check for missing dependencies
echo "Checking for missing libraries..."
ldd /usr/local/bin/python3.12 | grep "not found" || echo "All dependencies satisfied"

echo "Done! Python ${PYTHON_VERSION} installed successfully."
echo "Open a new shell (or run: source ~/.bashrc) to use 'python3.12' and 'pip3.12'."

# Optional: Install debugpy
# python3.12 -m pip install debugpy
