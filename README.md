# Tiny Drive

Tiny Drive connects WebDAV folders and SMB shares to Windows File Explorer. The same Windows x64 executable supports a graphical interface and a command line.

**[Download the portable executable](./portable/TinyDrive.exe?raw=true)** · **[Read the English user guide](./portable/README.md)**

## Use the portable version

Download `TinyDrive.exe` from the [portable folder](./portable) and double-click it on Windows x64. You can run it from a local folder or a USB drive. Connection settings and extracted tools stay on each PC under `%LOCALAPPDATA%\TinyDrive`.

1. Select **WebDAV** or **Samba (SMB)**. Enter the full WebDAV URL (for example, `https://nas.example.com/dav/`) or the SMB share path (for example, `\\nas\share`).
2. Choose a drive letter and a display name. Click **연결 시작** (Start) and enter your credentials. On the first WebDAV connection, Windows may ask you to approve the bundled WinFsp driver installation. SMB uses the built-in Windows client.
3. Open **This PC** in File Explorer. The drive appears under the letter and name you chose.

Click **X** to hide the window in the system tray. Click the Tiny Drive tray icon to reopen it, or right-click and choose **종료** (Exit) to quit the app. The drive stays connected until you click **정지** (Stop) or sign out. Reopen the app and click **정지** (Stop) to disconnect. The app remembers your username and asks for the password on the next new connection.

Select **Windows 로그인 시 실행** in the main window to launch Tiny Drive when you sign in to Windows. Clearing it removes the shortcut from your Startup folder. If you move the portable executable, enable this option again at its new location.

To reconnect after restarting Windows, select **앱 실행 시 자동 복원** in the login dialog when connecting. Tiny Drive encrypts the connection credentials for the current Windows user on this PC. After reboot, open the app to restore the drive. Clicking **Stop** removes the saved reconnect credentials and disables automatic restoration. If the drive letter is occupied, automatic restoration leaves the other drive in place.

## Build from source

On Windows x64, install Rust and Cargo, then run the following commands in the repository root.

```powershell
.\prepare-runtime.ps1
cargo build --locked --release
.\target\release\tiny-drive.exe
```

The preparation script downloads the pinned rclone and WinFsp releases and checks their SHA-256 hashes. Cargo embeds the runtime files in the executable. See [third-party licenses](./vendor).

WinFsp - Windows File System Proxy, Copyright (C) Bill Zissimopoulos. [WinFsp repository](https://github.com/winfsp/winfsp)
