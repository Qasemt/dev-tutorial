# Python on "rk_a" (Rockchip)

Install a portable Python 3.12.5 package on a Debian/Ubuntu Rockchip board with [`download_and_install_python.sh`](./download_and_install_python.sh).

The script needs `apt`, so it is **not** for Buildroot boards. For those, use [Cross-compile Python 3.12 for 64-bit ARM Buildroot](../../cross-compile-python-aarch64-buildroot.md) (`aarch64`) or [for 32-bit ARM](../../cross-compile-python-armhf.md) (`armv7l`).

The package itself is not in this repo: build it with [Python on Boards](../../readme.md) step 2 on a board of the same architecture, or take it from wherever you keep built packages. Its name must contain the board's `uname -m` (`python-3.12.5-aarch64.tar.gz`, `python-3.12.5-armv7l.tar.gz`); the script refuses a package built for another architecture.

```bash
# Download the script
wget https://raw.githubusercontent.com/Qasemt/dev-tutorial/master/docs/toolchain/Python/board/rk_a/download_and_install_python.sh

# Or with curl
# curl -L https://raw.githubusercontent.com/Qasemt/dev-tutorial/master/docs/toolchain/Python/board/rk_a/download_and_install_python.sh -o download_and_install_python.sh

# Make it executable
chmod +x download_and_install_python.sh

# Run it with the package path
bash download_and_install_python.sh <PATH_TO>/python-3.12.5-$(uname -m).tar.gz
```
