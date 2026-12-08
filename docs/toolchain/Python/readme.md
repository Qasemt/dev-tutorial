## Use a Prebuilt Package
```bash
sudo apt update

sudo apt install python3-pip 
sudo apt install build-essential python3-dev gcc-aarch64-linux-gnu
```
## build via source python 
```bash
wget https://www.python.org/ftp/python/3.12.5/Python-3.12.5.tar.xz

if ! command -v xz &> /dev/null; then
    echo "xz-utils is not installed. Installing now..."
    apt update && apt install -y xz-utils
else
    echo "xz-utils is already installed."
fi
tar -xf Python-3.12.5.tar.xz
cd Python-3.12.5
sudo apt-get install libssl-dev libsqlite3-dev nano screen

screen -S setup_python
# reconnect to screen setup_python
#screen -r setup_python or screen -D -r setup_python

sudo apt install -y build-essential pkg-config libssl-dev zlib1g-dev \
libncurses5-dev libreadline-dev libffi-dev libsqlite3-dev libbz2-dev \
liblzma-dev libgdbm-dev libnss3-dev libedit-dev uuid-dev

./configure --enable-optimizations --with-ssl --with-sqlite3  --with-ensurepip=install  
make -j$(nproc)
sudo make altinstall
```

## Step 2: Create Portable Package on Source Board

Don't tar `/usr/local` as-is. An untrimmed RK3568 package measured 113 MB (393 MB unpacked), and almost all of it is not needed on a target board:

| What | Size (unpacked) | Why it can go |
| :--- | :--- | :--- |
| `libpython3.12.a`, twice (`lib/` and `lib/python3.12/config-3.12-*/`) | 159 MB | Static lib, only for building C extensions / embedding |
| `lib/python3.12/test` + its `__pycache__` | 121 MB | Python's own test suite |
| `__pycache__` of the stdlib (3 `.pyc` per module: plain, `opt-1`, `opt-2`) | 38 MB | Python rebuilds `.pyc` files on first import |
| debug symbols in `bin/python3.12` | ~27 MB | `strip` removes them (33 MB → ~6 MB) |

Copy the install into a separate folder, trim the copy, then pack it. `/usr/local` on the source board stays untouched:

```bash
P=~/python-pkg
rm -rf $P && mkdir -p $P/bin $P/lib $P/include $P/share/man/man1
cd /usr/local
cp -a bin/python3.12 bin/pip3.12 bin/idle3.12 bin/pydoc3.12 bin/python3.12-config $P/bin/
cp -a lib/python3.12 lib/libpython3.12* $P/lib/
cp -a include/python3.12 $P/include/
cp -a share/man/man1/python3.12* $P/share/man/man1/

# Trim: test suite, static lib, bytecode cache, debug symbols
cd $P
rm -rf lib/python3.12/test lib/python3.12/idlelib/idle_test \
       lib/python3.12/tkinter lib/python3.12/turtledemo \
       lib/python3.12/lib-dynload/_test* lib/python3.12/lib-dynload/_ctypes_test* \
       lib/python3.12/lib-dynload/xxlimited*
rm -f  lib/libpython3.12.a lib/python3.12/config-3.12-*/libpython3.12.a
find . -name __pycache__ -prune -exec rm -rf {} +
strip bin/python3.12 lib/python3.12/lib-dynload/*.so

# Pack with root ownership: without --owner/--group the tarball keeps your UID,
# and on the target that UID may belong to a system user (seen: dhcpcd owning /usr/local)
tar --owner=0 --group=0 --numeric-owner -czf ~/python-3.12.5-$(uname -m).tar.gz -C $P .

# Check archive size
ls -lh ~/python-3.12.5-*.tar.gz
```
<!-- UNVERIFIED: needs a check on real hardware -->

The same trimming, applied to the [aarch64 cross-build](./cross-compile-python-aarch64-buildroot.md#5-check-the-binary-and-build-the-package), gives a 14 MB package. Without `libpython3.12.a` you can't build C extensions on the target; build wheels on the source board instead, see [Wheel Management](./whl_managment.md). `lib/python3.12/site-packages` is copied as-is, so anything you `pip install`ed on the source board ships too.

The package still depends on the target having the same system libraries as the source board (Step 3). A Buildroot target has no `apt` and is missing several of them (`libffi.so.7`, `libbz2.so.1.0`, `liblzma.so.5`, `libncursesw.so.6`): use the self-contained [aarch64 Buildroot package](./cross-compile-python-aarch64-buildroot.md) for those boards.

## Step 3: Install Dependencies on Target Board
On the target board, install required runtime libraries:

```bash
sudo apt update
sudo apt install -y libssl-dev libsqlite3-dev libffi-dev \
    libbz2-dev liblzma-dev libreadline-dev zlib1g-dev \
    libncurses5-dev libgdbm-dev uuid-dev
```
### Step 4: Transfer and Install on Target Board
Method A: Direct SCP Transfer
```bash
# From source board
scp python-3.12.5-*.tar.gz user@target-board-ip:~/Downloads/

# On target board
sudo tar xzf ~/Downloads/python-3.12.5-*.tar.gz -C /usr/local/
```
Method B: Using USB Drive
```bash
# Copy to USB on source board
cp ~/python-3.12.5-*.tar.gz /media/usb/

# On target board
sudo tar xzf /media/usb/python-3.12.5-*.tar.gz -C /usr/local/
```

Step 5: Configure on Target Board
```bash
# Update shared library cache
sudo ldconfig

# Create symlinks (optional)
sudo ln -sf /usr/local/bin/python3.12 /usr/local/bin/python3
sudo ln -sf /usr/local/bin/pip3.12 /usr/local/bin/pip3

# Add to PATH if not already there
echo 'export PATH="/usr/local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```
Step 6: Verify Installation
```bash
# Check Python version
python3.12 --version
# Expected: Python 3.12.5

# Check pip
pip3.12 --version

# Verify SSL works
python3.12 -c "import ssl; print(ssl.OPENSSL_VERSION)"

# Verify SQLite3 works
python3.12 -c "import sqlite3; print(sqlite3.sqlite_version)"

# Check for missing dependencies
ldd /usr/local/bin/python3.12 | grep "not found"
# Should return nothing
```



## pp vi proxy 
```bash
pip3 install lgpio --proxy http://172.20.10.1:3128
```

## install debugpy in linux board 
```bash
python3 -m pip install debugpy
```

---

See also: [Python install script for the "rk_a" Rockchip board](./board/rk_a/readme.md) — installs a step 2 package on a Debian/Ubuntu board (needs `apt`)

See also: [Cross-compile Python 3.12 for 32-bit ARM (RK3506G2)](./cross-compile-python-armhf.md) — 32-bit Buildroot boards (`uname -m` = `armv7l`) with no compiler or `apt`

See also: [Cross-compile Python 3.12 for 64-bit ARM Buildroot (RK3568)](./cross-compile-python-aarch64-buildroot.md) — 64-bit Buildroot boards (`uname -m` = `aarch64`) with no compiler or `apt`
