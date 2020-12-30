#! /usr/bin/env bash

rm -rf bin/ include/ lib/ libexec/ sh3eb-elf/ share/
rm -rf binutils-*/ binutils-*.tar.* gcc-*/ gcc-*.tar.*
rm -rf build-binutils/ build-gcc/

echo "<sh-elf-gcc> You can now remove $1/bin from your PATH."
