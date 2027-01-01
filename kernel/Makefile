CFLAGS = -m32 -ffreestanding -fno-pie -fno-stack-protector -nostdlib -O2 -Wall -Wextra

all: build/kernel.elf

build/kernel.elf: boot.asm kernel.c linker.ld
	mkdir -p build
	nasm -f elf32 boot.asm -o build/boot.o
	gcc $(CFLAGS) -c kernel.c -o build/kernel.o
	ld -m elf_i386 -n -T linker.ld -o $@ build/boot.o build/kernel.o

test: build/kernel.elf
	timeout 10 qemu-system-i386 -kernel build/kernel.elf -display none -serial file:build/serial.log || true
	grep "Superflash kernel OK" build/serial.log

clean:
	rm -rf build

.PHONY: all test clean
