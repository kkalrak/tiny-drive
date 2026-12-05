# Tiny Drive for Windows x64

Download [TinyDrive.exe](./TinyDrive.exe?raw=true) and double-click it. You can move the executable to another folder or USB drive. The app extracts its bundled WebDAV tools and saves connection settings under `%LOCALAPPDATA%\TinyDrive` on each PC. The first WebDAV mount requires the bundled WinFsp driver to be installed on that PC. Windows may ask for administrator approval. SMB uses the Windows network client.

## Connect a drive

1. Choose **연결 방식** (protocol). Select **WebDAV** and enter the full server URL, including its port and folder if required, or select **Samba (SMB)** and enter a UNC share path such as `\\nas\share`.
2. Choose **드라이브 문자** (drive letter) and **탐색기 표시 이름** (display name).
3. Click **연결 시작** (Start), enter your credentials, then click **연결** (Connect).
4. Open **This PC** in File Explorer and select the drive. You can also enter its path, such as `Z:\`, in the address bar.

Click **X** to hide the window in the system tray and keep the drive connected. Click the tray icon to reopen the window, or right-click and choose **종료** (Exit) to quit the app. Reopen the app to manage it. Click **정지** (Stop) to disconnect. The drive stays stopped when you reopen the app. A new connection remembers the username and prompts for the password again.

If the letter already belongs to a supported network mount, choose **No** to keep it or **Yes** to replace it after the new credentials are checked. If a forced disconnection warning appears, close open files and let uploads finish first.

Select **Windows 로그인 시 실행** in the main window to launch Tiny Drive when you sign in to Windows. Clearing it removes the shortcut from your Startup folder. If you move the portable executable, enable this option again at its new location.

To reconnect after restarting Windows, select **앱 실행 시 자동 복원** in the login dialog when connecting. Tiny Drive encrypts the connection credentials for the current Windows user on this PC. After reboot, open the app to restore the drive. Clicking **Stop** removes the saved reconnect credentials and disables automatic restoration. If the drive letter is occupied, automatic restoration leaves the other drive in place.

## Command line

Run these commands from the folder containing the executable. Replace the example address and username with your own.

```powershell
.\TinyDrive.exe --help
.\TinyDrive.exe list 'https://nas.example.com/dav/' alice
.\TinyDrive.exe webdav Z: 'https://nas.example.com/dav/' alice
.\TinyDrive.exe smb Y: '\\nas\share' alice
.\TinyDrive.exe disconnect Y:
```

Press Ctrl+C in the mounting terminal to stop a CLI WebDAV mount. The `disconnect` command is for SMB.

WinFsp - Windows File System Proxy, Copyright (C) Bill Zissimopoulos. [WinFsp repository](https://github.com/winfsp/winfsp)
