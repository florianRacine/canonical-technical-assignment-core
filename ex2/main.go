package main

import (
    "crypto/rand"
    "fmt"
    "io"
    "os"
)

// Shred overwrites a file 3 times with random data and deletes it.
func Shred(path string) error {
    // Open file for read/write
    file, err := os.OpenFile(path, os.O_WRONLY, 0)
    if err != nil {
        return fmt.Errorf("failed to open file: %w", err)
    }
    defer file.Close()

    // Get file size
    info, err := file.Stat()
    if err != nil {
        return fmt.Errorf("failed to stat file: %w", err)
    }
    size := info.Size()

    bufferSize := 4096
    buffer := make([]byte, bufferSize)

    // Overwrite 3 times
    for i := 0; i < 3; i++ {
        if _, err := file.Seek(0, 0); err != nil {
            return fmt.Errorf("seek failed: %w", err)
        }

        remaining := size
        for remaining > 0 {
            chunkSize := bufferSize
            if int64(chunkSize) > remaining {
                chunkSize = int(remaining)
            }

            // Fill buffer with cryptographically secure random data
            if _, err := io.ReadFull(rand.Reader, buffer[:chunkSize]); err != nil {
                return fmt.Errorf("random generation failed: %w", err)
            }

            if _, err := file.Write(buffer[:chunkSize]); err != nil {
                return fmt.Errorf("write failed: %w", err)
            }

            remaining -= int64(chunkSize)
        }

        // Ensure data is flushed to disk
        if err := file.Sync(); err != nil {
            return fmt.Errorf("sync failed: %w", err)
        }
    }

    file.Close()

    // Delete file
    if err := os.Remove(path); err != nil {
        return fmt.Errorf("failed to delete file: %w", err)
    }

    return nil
}

func main() {
    if len(os.Args) < 2 {
        fmt.Println("Usage: go run main.go <file>")
        return
    }

    err := Shred(os.Args[1])
    if err != nil {
        fmt.Println("Error:", err)
        return
    }

    fmt.Println("Done")
}
