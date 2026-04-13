#!/bin/bash
set -e

# --- Step 0: Clean everything except run.sh ---
echo "==> Cleaning up old files..."
find . -maxdepth 1 ! -name 'run.sh' ! -name '.' -exec rm -rf {} +

# --- Step 1: Create minimal init.c ---
echo "==> Step 1: Creating minimal init.c"
cat > init.c << 'EOF'
#include <stdint.h>

void _start() {
    const char msg[] = "Hello from init!\n";

    // syscall: write(1, msg, len)
    uint64_t fd = 1;
    uint64_t buf = (uint64_t)msg;
    uint64_t len = sizeof(msg) - 1;

    asm volatile (
        "mov $1, %%rax\n"   // sys_write
        "mov %0, %%rdi\n"
        "mov %1, %%rsi\n"
        "mov %2, %%rdx\n"
        "syscall\n"
        :
        : "r"(fd), "r"(buf), "r"(len)
        : "rax", "rdi", "rsi", "rdx"
    );

    // syscall: exit(0)
    asm volatile (
        "mov $60, %%rax\n"  // sys_exit
        "xor %%rdi, %%rdi\n"
        "syscall\n"
        :
        :
        : "rax", "rdi"
    );
}
EOF

# --- Step 2: Compile init ---
echo "==> Step 2: Compiling init"
gcc -static -nostdlib -o init init.c
chmod +x init
echo "Compiled init binary and set executable permission"

# --- Step 3: Create initramfs ---
echo "==> Step 3: Creating initramfs"
rm -rf initramfs
mkdir -p initramfs
cp init initramfs/
cd initramfs
find . | cpio -H newc -o | gzip > ../initramfs.cpio.gz
cd ..
echo "initramfs.cpio.gz created"

# --- Step 4: Download Linux kernel if not present ---
KERNEL_DEB=kernel.deb
KERNEL_VERSION=6.19.0-061900
if [ ! -f "$KERNEL_DEB" ]; then
    echo "==> Step 4: Downloading Ubuntu 64-bit $KERNEL_VERSION kernel"
    wget https://kernel.ubuntu.com/mainline/v6.19/amd64/linux-image-unsigned-${KERNEL_VERSION}-generic_${KERNEL_VERSION}.202602082231_amd64.deb -O $KERNEL_DEB
fi

# --- Step 5: Extract bzImage ---
echo "==> Step 5: Extracting bzImage"
rm -rf kernel
mkdir -p kernel
dpkg-deb -x $KERNEL_DEB kernel
KERNEL_BZIMAGE=$(find kernel -name "vmlinuz*")
if [ -z "$KERNEL_BZIMAGE" ]; then
    echo "Error: bzImage not found!"
    exit 1
fi
echo "Found kernel bzImage: $KERNEL_BZIMAGE"

# --- Step 6: Run QEMU with initramfs ---
echo "==> Step 6: Running QEMU"
qemu-system-x86_64 \
    -kernel "$KERNEL_BZIMAGE" \
    -initrd initramfs.cpio.gz \
    -nographic \
    -append "console=ttyS0 init=/init" \
    -m 256M
