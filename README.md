# Canonical Technical Assignment

GitHub repository: https://github.com/<your-username>/<repo-name>

---

## ex1 — QEMU Linux
Boot script runs a minimal AMD64 Linux system in QEMU and prints "hello world" at boot.

Assumptions: QEMU installed, kernel/initramfs available or downloaded, no user input.

---

## ex2 — Go Shred Tool
Shred(path) overwrites a file 3 times with secure random data, flushes to disk, then deletes it.

Run: cd ex2 && go run main.go randomFile

Test cases: normal/empty/large files, missing file, permissions, directory, symlink.

Use: secure file deletion (limited on SSD/journaling filesystems).
