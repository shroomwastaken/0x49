#!/usr/bin/bash

mkdir -v -p build

nasm -f elf32 ./src/main.s -g -o build/0x49.o
ld -m elf_i386 build/0x49.o -o build/0x49
rm build/0x49.o