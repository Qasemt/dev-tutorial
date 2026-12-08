# Cross-compile Python 3.12 for 64-bit ARM Buildroot (RK3568)

Build a self-contained Python 3.12.5 package on an x86_64 Linux PC with the board's `aarch64-none-linux-gnu` GCC toolchain, then install it on a Buildroot board that has no compiler and no `apt`.

This is the 64-bit sibling of [Cross-compile Python 3.12 for 32-bit ARM](./cross-compile-python-armhf.md). Same method, plus the extra libraries a Buildroot rootfs doesn't have, and two Buildroot quirks that break pip.

**Tested with:**

| | |
| :--- | :--- |
| Build host | Debian 12 x86_64 |
| Toolchain | GNU Toolchain for the A-profile Architecture `10.2-2020.11`, `aarch64-none-linux-gnu` (GCC 10.2.1, glibc 2.31) |
| Target | Rockchip RK3568, Buildroot 2021.11, kernel 5.10, glibc 2.37 |
| Python | 3.12.5 |
| Deps | zlib 1.3.1, libffi 3.4.6, OpenSSL 3.0.15, SQLite 3.46.1, bzip2 1.0.8, xz 5.4.6, ncurses 6.4, readline 8.2 |

The result is a ~14 MB `.tar.gz` that unpacks into `/usr/local`. On the board: `ssl`, `hashlib`, `sqlite3`, `ctypes`, `zlib`, `bz2`, `lzma`, `readline`, `curses`, `venv` import, pip 24.2 is preinstalled, `pip download` works over HTTPS, and `python3 -m venv` works. Every binary in the package needs at most `GLIBC_2.30`, so it should run on any aarch64 glibc board with glibc ≥ 2.30.

## Check the board first

```bash
uname -m
/lib/libc.so.6 | head -1
ls /lib/ld-linux-*
```

```text
aarch64
GNU C Library (Buildroot) stable release version 2.37.
/lib/ld-linux-aarch64.so.1
```

If `uname -m` says `aarch64`, use this page. An armhf (32-bit) package on an aarch64 rootfs fails with a misleading `/usr/local/bin/python3.12: No such file or directory`, because the board has no `/lib/ld-linux-armhf.so.3`. Same for the reverse.

## Prerequisites

- **A native Python 3.12 on the build host**, passed as `--with-build-python`. Build it with the [native build steps](./readme.md#build-via-source-python); it lands in `/usr/local/bin/python3.12`. The host pip in it is also used to preinstall pip into the package (step 5).
- **The board's toolchain.** For RK3568 it's the `aarch64-none-linux-gnu` one from the board SDK. Its glibc (2.31) must not be newer than the board's.
- About 1.5 GB of free disk space.

## The steps people miss

Everything in [the armhf page's list](./cross-compile-python-armhf.md#the-steps-people-miss) applies here too (sysroot has only glibc, no `--enable-optimizations`, `config.site` is mandatory, `--with-ensurepip=install` installs nothing). On top of that:

- **A Buildroot rootfs has fewer libraries than Debian.** A package built on a Debian/Ubuntu board links against `libffi.so.7`, `libbz2.so.1.0`, `liblzma.so.5`, `libncursesw.so.6` and `libgdbm.so.6`. A typical Buildroot image has none of them (it has `libffi.so.8` and non-wide `libncurses.so.6`), so `ctypes`, `bz2`, `lzma` and `curses` fail with `cannot open shared object file`. Cross-build all of them and ship them inside the package.
- **libffi installs into `lib64` on aarch64**, while its `.pc` file says `lib`. Pass `--disable-multi-os-directory` so everything lands in one `lib`.
- **Pack with `--owner=0 --group=0`.** Without it, the tarball records your PC's UID. On the board that UID can belong to a system user (seen: `dhcpcd`), and extracting with `-C /usr/local` hands `/usr/local` itself to that user.
- **Buildroot `/etc/os-release` can crash pip.** The Rockchip SDK image writes a `BUILD_INFO="..."` line with an extra trailing `"`. pip's bundled `distro` module parses that file with `shlex` and every network command dies with `ValueError: No closing quotation`. Fix the file on the board (step 7).
- **Buildroot has no CA certificates.** `/etc/ssl/certs` is empty, so `urllib`/`requests` fail with `CERTIFICATE_VERIFY_FAILED`. pip itself still works because it carries its own `certifi` bundle. Copy that bundle to `/etc/ssl/cert.pem` (step 7).

## 1. Set up the environment

Point `TOOLCHAIN` at the folder that contains `bin/aarch64-none-linux-gnu-gcc`:

```bash
export TOOLCHAIN=<PATH_TO_TOOLCHAIN>     # e.g. ~/work_space/tools_board/toolchains/rk3568
export HOST=aarch64-none-linux-gnu
export W=$HOME/xpython-aarch64           # work dir
export STAGE=$W/stage                    # cross-built deps land here
export OUT=$W/out                        # Python install root
export S=$STAGE/usr/local

export PATH=$TOOLCHAIN/bin:$PATH
export CC=$HOST-gcc CXX=$HOST-g++ AR=$HOST-ar RANLIB=$HOST-ranlib STRIP=$HOST-strip

mkdir -p $W/src $STAGE $OUT
$CC --version
```

```text
aarch64-none-linux-gnu-gcc (GNU Toolchain for the A-profile Architecture 10.2-2020.11 (arm-10.16)) 10.2.1 20201103
```

Every later step assumes this shell, so run them all in the same terminal.

## 2. Cross-build the dependencies

Download the sources:

```bash
cd $W/src
wget https://zlib.net/fossils/zlib-1.3.1.tar.gz
wget https://github.com/libffi/libffi/releases/download/v3.4.6/libffi-3.4.6.tar.gz
wget https://github.com/openssl/openssl/releases/download/openssl-3.0.15/openssl-3.0.15.tar.gz
wget https://www.sqlite.org/2024/sqlite-autoconf-3460100.tar.gz
wget https://sourceware.org/pub/bzip2/bzip2-1.0.8.tar.gz
wget https://github.com/tukaani-project/xz/releases/download/v5.4.6/xz-5.4.6.tar.gz
wget https://ftp.gnu.org/gnu/ncurses/ncurses-6.4.tar.gz
wget https://ftp.gnu.org/gnu/readline/readline-8.2.tar.gz
wget https://www.python.org/ftp/python/3.12.5/Python-3.12.5.tar.xz
for f in *.tar.*; do tar -xf $f; done
```

zlib. Its `configure` isn't autoconf, so there is no `--host`. It picks up the cross compiler from `CC`:

```bash
cd $W/src/zlib-1.3.1
./configure --prefix=/usr/local
make -j$(nproc) && make install DESTDIR=$STAGE
```

libffi (needed for `ctypes`). `--disable-multi-os-directory` keeps it out of `lib64`:

```bash
cd $W/src/libffi-3.4.6
./configure --host=$HOST --prefix=/usr/local --disable-static --disable-multi-os-directory
make -j$(nproc) && make install DESTDIR=$STAGE
```

OpenSSL (needed for `ssl`, `hashlib`, and pip over HTTPS). `linux-aarch64` is OpenSSL's name for 64-bit ARM:

```bash
cd $W/src/openssl-3.0.15
./Configure linux-aarch64 shared no-tests --prefix=/usr/local --openssldir=/etc/ssl --libdir=lib
make -j$(nproc) && make install_sw DESTDIR=$STAGE
```

SQLite (needed for `sqlite3`):

```bash
cd $W/src/sqlite-autoconf-3460100
./configure --host=$HOST --prefix=/usr/local --disable-static
make -j$(nproc) && make install DESTDIR=$STAGE
```

bzip2 (needed for `bz2`). It has no `configure`; build the shared library with its own makefile and install it by hand:

```bash
cd $W/src/bzip2-1.0.8
make -f Makefile-libbz2_so CC="$CC" -j$(nproc)
install -m755 libbz2.so.1.0.8 $S/lib/
ln -sf libbz2.so.1.0.8 $S/lib/libbz2.so.1.0
ln -sf libbz2.so.1.0 $S/lib/libbz2.so
install -m644 bzlib.h $S/include/
```

xz (needed for `lzma`). Only the library, not the tools:

```bash
cd $W/src/xz-5.4.6
./configure --host=$HOST --prefix=/usr/local --disable-static \
  --disable-xz --disable-xzdec --disable-lzmadec --disable-lzmainfo --disable-scripts --disable-doc --disable-nls
make -j$(nproc) && make install DESTDIR=$STAGE
```

ncurses, wide-character build (needed for `curses` and by readline). `--disable-db-install` skips the terminfo database, which the board already has in `/usr/share/terminfo`:

```bash
cd $W/src/ncurses-6.4
./configure --host=$HOST --build=x86_64-linux-gnu --prefix=/usr/local \
  --with-shared --without-normal --without-debug --without-ada --without-cxx-binding \
  --without-progs --without-tests --without-manpages --enable-widec \
  --enable-pc-files --with-pkg-config-libdir=/usr/local/lib/pkgconfig \
  --with-default-terminfo-dir=/usr/share/terminfo \
  --with-terminfo-dirs=/usr/share/terminfo:/lib/terminfo \
  --disable-db-install --disable-stripping
make -j$(nproc) && make install DESTDIR=$STAGE
```

readline (arrow keys and history in the REPL). The two `bash_cv_*` values answer tests `configure` can't run when cross-compiling, and `SHLIB_LIBS` links it against ncursesw:

```bash
cd $W/src/readline-8.2
bash_cv_wcwidth_broken=no bash_cv_func_sigsetjmp=present \
./configure --host=$HOST --prefix=/usr/local --disable-static --with-curses \
  CPPFLAGS="-I$S/include" LDFLAGS="-L$S/lib"
make -j$(nproc) SHLIB_LIBS="-lncursesw" && make install DESTDIR=$STAGE
```

Drop the libtool `.la` files; they point at `/usr/local/lib` on the host:

```bash
rm -f $S/lib/*.la
```

## 3. Write `config.site`

```bash
cd $W/src/Python-3.12.5
cat > config.site <<'EOF'
ac_cv_file__dev_ptmx=yes
ac_cv_file__dev_ptc=no
ac_cv_buggy_getaddrinfo=no
EOF
```

## 4. Configure and build Python

```bash
cd $W/src/Python-3.12.5

CONFIG_SITE=$PWD/config.site \
CPPFLAGS="-I$S/include -I$S/include/ncursesw" \
LDFLAGS="-L$S/lib -Wl,-rpath-link,$S/lib -Wl,-rpath,/usr/local/lib" \
PKG_CONFIG_LIBDIR="$S/lib/pkgconfig" \
PKG_CONFIG_SYSROOT_DIR="$STAGE" \
./configure \
  --host=$HOST \
  --build=x86_64-linux-gnu \
  --prefix=/usr/local \
  --with-build-python=/usr/local/bin/python3.12 \
  --with-openssl=$S \
  --with-readline=readline \
  --with-ensurepip=no

make -j$(nproc)
make altinstall DESTDIR=$OUT
```

The flags are explained on the [armhf page](./cross-compile-python-armhf.md#4-configure-and-build-python). The extra `-I$S/include/ncursesw` is where ncurses puts its wide-character headers.

At the end of `configure`, check the module summary. These must say `yes`:

```text
checking for stdlib extension module _ctypes... yes
checking for stdlib extension module _curses... yes
checking for stdlib extension module _curses_panel... yes
checking for stdlib extension module readline... yes
checking for stdlib extension module _sqlite3... yes
checking for stdlib extension module zlib... yes
checking for stdlib extension module _bz2... yes
checking for stdlib extension module _lzma... yes
checking for stdlib extension module _ssl... yes
checking for stdlib extension module _hashlib... yes
```

`_dbm`, `_gdbm`, `nis`, `_tkinter` and `_uuid` show `missing`. That's fine: `import uuid` still works without `_uuid`, and the rest are rarely needed on a board.

## 5. Check the binary and build the package

Confirm the binary is aarch64 and has the rpath:

```bash
file $OUT/usr/local/bin/python3.12
$HOST-readelf -d $OUT/usr/local/bin/python3.12 | grep RPATH
```

```text
.../python3.12: ELF 64-bit LSB executable, ARM aarch64, version 1 (SYSV), dynamically linked, interpreter /lib/ld-linux-aarch64.so.1, for GNU/Linux 3.7.0, with debug_info, not stripped
 0x000000000000000f (RPATH)              Library rpath: [/usr/local/lib]
```

Assemble the package in a separate folder: Python, plus every dependency library, minus the test suite and the static `libpython3.12.a`:

```bash
P=$W/pkg
rm -rf $P && mkdir -p $P && cp -a $OUT/usr/local/. $P/ && cd $P

cp -a $S/lib/libssl.so.3 $S/lib/libcrypto.so.3 $S/lib/ossl-modules \
      $S/lib/libffi.so.8* $S/lib/libsqlite3.so.0* $S/lib/libz.so.1* \
      $S/lib/libbz2.so.1.0* $S/lib/liblzma.so.5* \
      $S/lib/libncursesw.so.6* $S/lib/libpanelw.so.6* \
      $S/lib/libreadline.so.8* $S/lib/libhistory.so.8* lib/

rm -rf lib/python3.12/test lib/python3.12/idlelib/idle_test \
       lib/python3.12/tkinter lib/python3.12/turtledemo \
       lib/python3.12/lib-dynload/_ctypes_test* lib/python3.12/lib-dynload/_test* \
       lib/python3.12/lib-dynload/xxlimited*
rm -f  lib/libpython3.12.a lib/python3.12/config-3.12-aarch64-linux-gnu/libpython3.12.a
find . -name __pycache__ -prune -exec rm -rf {} +
$STRIP bin/python3.12 lib/python3.12/lib-dynload/*.so lib/*.so.* lib/ossl-modules/*.so
```

Preinstall pip, so the board doesn't need the `ensurepip` step. pip is pure Python, so the host's pip can install the bundled wheel into the package. The generated `bin/pip3.12` gets the shebang `#!/usr/local/bin/python3.12`, which is the right path on the board too:

```bash
/usr/local/bin/python3.12 -m pip install --no-index --no-deps --no-compile --ignore-installed \
  --disable-pip-version-check --root $W/piproot --prefix /usr/local \
  lib/python3.12/ensurepip/_bundled/pip-24.2-py3-none-any.whl
cp -a $W/piproot/usr/local/lib/python3.12/site-packages/. lib/python3.12/site-packages/
cp -a $W/piproot/usr/local/bin/pip3.12 bin/
rm -rf $W/piproot
```

Check the highest glibc version the package needs. It must not be newer than the board's:

```bash
find bin lib -type f \( -name '*.so*' -o -name python3.12 \) -exec $HOST-objdump -T {} \; 2>/dev/null \
  | grep -oE 'GLIBC_[0-9.]+' | sort -Vu | tail -1
```

```text
GLIBC_2.30
```

Pack it with root ownership (see "The steps people miss"):

```bash
tar --owner=0 --group=0 --numeric-owner -czf $W/python-3.12.5-aarch64-glibc2.30.tar.gz -C $P .
cd $W && sha256sum python-3.12.5-aarch64-glibc2.30.tar.gz > python-3.12.5-aarch64-glibc2.30.tar.gz.sha256
ls -lh python-3.12.5-aarch64-glibc2.30.tar.gz
```

Removing `libpython3.12.a` means you can't build C extensions on the board (it has no compiler anyway). Build wheels on the host instead, see [Wheel Management](./whl_managment.md).

## 6. Test on the board without installing

Copy the package and run it from `/tmp`. The rpath points at `/usr/local/lib`, so point the loader at the test copy instead:

```bash
# on the PC
scp $W/python-3.12.5-aarch64-glibc2.30.tar.gz root@<BOARD_IP>:/tmp/

# on the board
mkdir -p /tmp/pytest && tar xzf /tmp/python-3.12.5-aarch64-glibc2.30.tar.gz -C /tmp/pytest
LD_LIBRARY_PATH=/tmp/pytest/lib /tmp/pytest/bin/python3.12 -c "import ssl, sqlite3, ctypes, bz2, lzma, readline, curses; print('ok')"
rm -rf /tmp/pytest
```

```text
ok
```

## 7. Install on the board

> **Warning**
> Extracting into `/usr/local` overwrites files with the same names there. If an older Python package (for example a wrong-architecture armhf one) is already in `/usr/local`, delete its files first — check with `ls -la /usr/local/bin /usr/local/lib`. Leftover armhf files in `lib/python3.12/lib-dynload` have different names and won't be overwritten. To undo the install, delete the files listed by `tar tzf python-3.12.5-aarch64-glibc2.30.tar.gz`.

```bash
tar xzf /tmp/python-3.12.5-aarch64-glibc2.30.tar.gz -C /usr/local
ln -sf python3.12 /usr/local/bin/python3
ln -sf pip3.12 /usr/local/bin/pip3
```

Add `/usr/local/bin` to `PATH` if it isn't there yet:

```bash
echo 'export PATH="/usr/local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

Check `/etc/os-release` for the extra quote (see "The steps people miss"):

```bash
grep BUILD_INFO /etc/os-release
```

```text
BUILD_INFO="<USER>@<BUILD_HOST> <BUILD_DATE> - rockchip_rk3568_defconfig""
```

> **Warning**
> The next command edits `/etc/os-release` in place. It keeps a backup; to undo, run `cp -p /etc/os-release.bak /etc/os-release`.

If the line ends in `""`, remove the extra quote:

```bash
cp -p /etc/os-release /etc/os-release.bak
sed -i 's/""$/"/' /etc/os-release
```

Give OpenSSL a CA bundle. The package's OpenSSL looks for `/etc/ssl/cert.pem`; pip's `certifi` bundle works for that:

```bash
cp /usr/local/lib/python3.12/site-packages/pip/_vendor/certifi/cacert.pem /etc/ssl/cert.pem
```

## 8. Verify on the board

```bash
python3 --version
pip3 --version
python3 -c "import ssl; print(ssl.OPENSSL_VERSION)"
python3 -c "import sqlite3; print(sqlite3.sqlite_version)"
python3 -c "import hashlib, ctypes, zlib, bz2, lzma, readline, curses, uuid, venv; print('ok')"
```

```text
Python 3.12.5
pip 24.2 from /usr/local/lib/python3.12/site-packages/pip (python 3.12)
OpenSSL 3.0.15 3 Sep 2024
3.46.1
ok
```

HTTPS and pip over the network:

```bash
python3 -c "import urllib.request; print(urllib.request.urlopen('https://pypi.org/simple/pip/', timeout=10).status)"
pip3 download --no-deps -d /tmp/piptest six && rm -rf /tmp/piptest
```

```text
200
Saved /tmp/piptest/six-1.17.0-py2.py3-none-any.whl
```

For project packages, use a venv, see [venv Guide](./venv-guide.md).

## Troubleshooting

| Symptom | Cause / fix |
| :--- | :--- |
| `/usr/local/bin/python3.12: No such file or directory` although `ls` shows the file | Wrong architecture: an armhf package on an aarch64 board (or the reverse). Compare `uname -m` with `file` on the PC. |
| `ImportError: libffi.so.7: cannot open shared object file` (or `libbz2.so.1.0`, `liblzma.so.5`, `libncursesw.so.6`) | A package built on a Debian/Ubuntu board, which expects those libraries on the system. Use the self-contained package from this page. |
| pip: `ValueError: No closing quotation` from `distro.py` / `shlex.py` | Extra `"` at the end of `BUILD_INFO` in `/etc/os-release`. Fix it (step 7). |
| `CERTIFICATE_VERIFY_FAILED` from `urllib` / `requests`, while pip works | No CA bundle on the board. Copy one to `/etc/ssl/cert.pem` (step 7), or point `SSL_CERT_FILE` at it. |
| `/usr/local` owned by `dhcpcd` or another system user after extracting | The tarball was packed without `--owner=0 --group=0`. Fix with `chown -R root:root /usr/local`, and repack. |
| `version 'GLIBC_2.xx' not found` | The board's glibc is older than the toolchain's. Build with the toolchain from the board's own SDK. |
| `configure: error: "..." has incompatible version 3.11 (expected: 3.12)` | `--with-build-python` points at a host Python that isn't 3.12. Build the native 3.12 first. |
