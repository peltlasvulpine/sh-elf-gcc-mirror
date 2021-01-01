#! /usr/bin/env bash

source util.sh
cd build

echo "$TAG Compiling gcc (usually 10-20 minutes)..."
run_quietly giteapc-build.log \
make -j$(nproc) all-gcc all-target-libgcc
