# SuperH toolchain: `sh-elf-gcc`

This repository provides scripts to automatically compile and install an SH3/SH4-compatible [GCC cross-compiler](https://gcc.gnu.org/). GCC is a collection of compilers most commonly used for C/C++.

The following three methods can be used to install the compiler with different levels of automation.

Note that this repository should usually be built twice: first to build the compiler, and then after the libc is installed to build the C++ library.

## Method 1: Using GiteaPC

The most common way to install this compiler is for the fxSDK, and it can be automated with [GiteaPC](/Lephenixnoir/GiteaPC):

```bash
% giteapc install Lephenixnoir/sh-elf-gcc
# After you install the libc, do it again
```

This installs GCC (and binutils if missing) in the fxSDK's SuperH system root. Note that at first it will *not* install the C++ standard library libstdc++, because it requires the C standard library which is not available at this stage. After you install [fxlibc](/Vhex-Kernel-Core/fxlibc/) you should run GiteaPC's install command again, and this time the scripts will build libstdc++. The GiteaPC tutorial has more detailed instructions about this two-stage process.

A `:any` configuration is provided in case you already have another version of GCC installed in the fxSDK sysroot and want to keep using it (ie. skip a version upgrade). This will mark this repository as installed, so other repositories depending on it can build, without actually compiling binutils.

```bash
% giteapc install Lephenixnoir/sh-elf-gcc:any
```

A `:clean` configuration is also provided if you want to clean up the source and build files automatically after the second pass. This frees up some disk space.

```bash
% giteapc install Lephenixnoir/sh-elf-gcc:clean
```

## Method 2: Manually running the scripts

Make sure to previously install:

* [fxSDK](https://gitea.planet-casio.com/Lephenixnoir/fxsdk) ≥ 2.8.1 (provides the sysroot)
* [binutils for SuperH](https://gitea.planet-casio.com/Lephenixnoir/sh-elf-binutils)
* Most of the [requirements for GCC](https://gcc.gnu.org/install/prerequisites.html) are checked in the binutils `configure.sh`

Follow the same procedure as for binutils; preferably use the same `PREFIX`.

```bash
% make -f giteapc.make configure build install PREFIX="$HOME/.local"
```

## Method 3: Fully manually

First here is the [guide for installing GCC](https://gcc.gnu.org/install/index.html) and here is [the one for libstdc++](https://gcc.gnu.org/onlinedocs/libstdc++/manual/setup.html).

Get your GCC version of choice from [gcc.gnu.org](https://ftp.gnu.org/gnu/gcc/) and extract the archive.

**Warning:** GCC 12.1 and GCC 12.2 on your host computer (ie. the one you see with `gcc --version`) has a [critical bug](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=106609) which causes it to incorrectly compile sh-elf-gcc starting from version 12. If your host GCC is version 12.1 or 12.2, stick to version 11.1 for the SuperH compiler.

If using GCC 11.1 (or possibly earlier) for the SuperH compiler, we need to patch the libstdc++ configure script because it tries to run tests that are too advanced for our setup and not actually intended to run on cross-compilers. GCC 12 has this patch upstream.

```bash
% patch -u -N -p0 < patches/gcc-11.1.0-libstdc++-v3-skip-dlopen.patch
```

Also download prerequisites if you don't have them system-wide.

```bash
% cd gcc-$VERSION
% ./contrib/download_prerequisites
% cd ..
```

Now choose a prefix for install. If you're installing for the fxSDK, you must use `$(fxsdk path sysroot)`, otherwise anything that is isolated from the native OS is fine.

```bash
% SYSROOT="$(fxsdk path sysroot)"
```

Because the binutils is called `sh-elf-` and not `sh3eb-elf-`, GCC won't find it on PATH alone. Symlink them to `$SYSROOT/sh3eb-elf/bin`:

```bash
% mkdir -p "$SYSROOT/sh3eb-elf/bin"
% for TOOL in as ld ar ranlib; do \
    ln -sf $(command -v sh-elf-$TOOL) "$SYSROOT/sh3eb-elf/bin/$TOOL" \
  done
```

You can then configure and build GCC.

```bash
% mkdir build && cd build
% ../gcc-$VERSION/configure                 \
    --prefix="$SYSROOT"                     \
    --target="sh3eb-elf"                    \
    --with-multilib-list="m3,m4-nofpu"      \
    --enable-languages="c,c++"              \
    --without-headers                       \
    --program-prefix="sh-elf-"              \
    --enable-libssp                         \
    --enable-lto                            \
    --enable-clocale="generic"              \
    --enable-libstdcxx-allocator            \
    --disable-threads                       \
    --disable-libstdcxx-verbose             \
    --enable-cxx-flags="-fno-exceptions"
```

* `--without-headers`: Also indicates a cross-compiler in many scenarios.
* `--enable-clocale="generic"`: Makes it easier to build the libstdc++.
* `--enable-libstdcxx-allocator`: Same; `=malloc` might be an option too.
* `--disable-threads`: Obvious.
* `--disable-libstdcxx-verbose`: For space; we don't always have stderr anyway.
* `--enable-cxx-flags="-fno-exceptions"`: Unless you have a kernel with exception support I guess.

Then build and install gcc.

```bash
% make -j$(nproc) all-gcc all-target-libgcc
% make install-strip-gcc install-strip-target-libgcc
```

The next step is to install the libc. The standard fxSDK setup is to install [OpenLibm](https://gitea.planet-casio.com/Lephenixnoir/OpenLibm) and [fxlibc](https://gitea.planet-casio.com/Vhex-Kernel-Core/fxlibc/). Feel free to experiment. Make sure the includes and libraries end up in `$SYSROOT/sh3eb-elf/{bin,include}` since this is where GCC looks in hosted-like situations.

Once the libc is available we can come back to GCC's build folder and actually compile libstdc++.

```bash
# Install the libc, then:
% make -j$(nproc) all-target-libstdc++-v3
% make install-strip-target-libstdc++-v3
```

You can then clean up the source archive, source files, and build folder if needed. Link add-ins with `-lm -lstdc++ -lc -lgcc` in this order for the best results.

## Notes for developers

The following are notes for people tinkering with GCC.

### Running the testsuite

Based on [discussions on the `gcc-patches` mailing list](https://gcc.gnu.org/pipermail/gcc-patches/2024-July/656514.html), here's one method to run the GCC testsuite to validate that the compiler works (and support patches). For a patch test, you'll want to run the test suite twice, one with a version of GCC that doesn't include the patch, and one for a version that does include it, so you can check for regressions. Not all the tests will pass so this comparison is necessary.

First, remove any other builds of `sh-elf-gcc` from your PATH so nothing interferes.

```bash
% export PATH="..."
```

In a clean folder `${TOP}`, grab copies of binutils-gdb, newlib, and gcc (likely a symlink to your edits).

```bash
% cd ${TOP}
% git clone git://sourceware.org/git/binutils-gdb.git
% git clone https://sourceware.org/git/newlib-cygwin.git newlib
% ln -sf <YOUR_PATH_TO_GCC> gcc
```

First build binutils and GDB, then GCC (just the compiler), the newlib, then finally the rest of GCC.

```bash
% PREFIX="<YOUR_PREFIX>"

# binutils and gdb
% cd ${TOP}/build-binutils-gdb
% ../binutils-gdb/configure --target=sh-elf --prefix="$PREFIX" --disable-nls --disable-werror --enable-initfini-array
% make all
% make install

# GCC (just the compiler)
% cd ${TOP}/build-gcc
% ../gcc/configure --target=sh-elf --prefix="$PREFIX" --enable-languages=c,c++,lto --disable-nls --disable-werror --with-newlib --enable-lto --enable-multilib --disable-libstdcxx-verbose
% make all-gcc
% make install-gcc

# newlib
% cd ${TOP}/build-newlib
% CFLAGS_FOR_TARGET="-Wno-error=implicit-function-declaration -Wno-implicit-int" ../newlib/configure --target=sh-elf --prefix="$PREFIX" --enable-lto --enable-multilib
% make all
% make install

# GCC (full)
% cd ${TOP}/build-gcc
% rm -rf *
% ../gcc/configure --target=sh-elf --prefix="$PREFIX" --enable-languages=c,c++,lto --disable-nls --disable-werror --with-newlib --enable-lto --enable-multilib --disable-libstdcxx-verbose
% make all
% make install
```

Finally, run the tests in the GCC build folder. Make sure to include some -j in there as it will be slow.

```bash
% cd ${TOP}/build-gcc
% make check -j8 RUNTESTFLAGS="--target_board=sh-sim\{-m2/-ml,-m2/-mb,-m4-nofpu/-mb\} 2>&1 | tee tests-vanilla.log"
```
