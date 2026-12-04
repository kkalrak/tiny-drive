# Tiny Drive

Tiny Drive connects WebDAV folders and SMB shares to Windows File Explorer. The same Windows x64 executable supports a graphical interface and a command line.

**[Download the portable executable](./portable/TinyDrive.exe?raw=true)** · **[Read the English user guide](./portable/README.md)**

## Build from source

On Windows x64, install Rust and Cargo, then run the following commands in the repository root.

```powershell
.\prepare-runtime.ps1
cargo build --locked --release
.\target\release\tiny-drive.exe
```

The preparation script downloads the pinned rclone and WinFsp releases and checks their SHA-256 hashes. Cargo embeds the runtime files in the executable. See [third-party licenses](./vendor).

WinFsp - Windows File System Proxy, Copyright (C) Bill Zissimopoulos. [WinFsp repository](https://github.com/winfsp/winfsp)
