# Tiny Drive

Windows 탐색기에 WebDAV 또는 Samba(SMB) 공유 폴더를 드라이브로 연결하는 Rust 앱입니다.

## Windows x64 빌드

Rust와 Cargo가 설치된 환경에서 실행합니다.

```powershell
.\prepare-runtime.ps1
cargo build --locked --release
.\target\release\tiny-drive.exe
```

빌드 준비 스크립트가 공식 rclone과 WinFsp 설치 파일을 받아 SHA-256을 검증합니다. 결과 EXE에는 두 구성 요소가 포함됩니다. CLI 명령은 `tiny-drive.exe --help`에서 확인할 수 있습니다.

WinFsp - Windows File System Proxy, Copyright (C) Bill Zissimopoulos. [WinFsp 저장소](https://github.com/winfsp/winfsp)
