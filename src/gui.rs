use std::{os::windows::process::CommandExt, process::Command};

#[link(name = "kernel32")]
unsafe extern "system" {
    fn FreeConsole() -> i32;
}

pub fn launch() -> std::io::Result<std::process::ExitStatus> {
    // Explorer creates a console for this dual-purpose executable. Detach only in GUI mode.
    unsafe {
        FreeConsole();
    }
    let system = std::env::var_os("SystemRoot").expect("Missing SystemRoot");
    let powershell =
        std::path::PathBuf::from(system).join(r"System32\WindowsPowerShell\v1.0\powershell.exe");
    let executable = std::env::current_exe().expect("Cannot locate Tiny Drive");

    let form = include_str!("gui.ps1");
    let script = if std::env::args().nth(2).as_deref() == Some("--interactive") {
        format!(
            "{}\n{}",
            r#"if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Add-Type -AssemblyName System.Windows.Forms; [void][Windows.Forms.MessageBox]::Show('일반 권한 탐색기에서 Tiny Drive를 실행하세요.'); return }"#,
            form
        )
    } else {
        format!("{}\n{}", include_str!("interactive.ps1"), form)
    };
    Command::new(powershell)
        .env("TINY_DRIVE_EXE", executable)
        .env("TINY_DRIVE_FORM", script)
        .env("TINY_DRIVE_RECOVERY", include_str!("recovery.cs"))
        .env("TINY_DRIVE_TASKBAR", include_str!("taskbar.cs"))
        .args([
            "-NoProfile",
            "-STA",
            "-Command",
            "& ([scriptblock]::Create($env:TINY_DRIVE_FORM))",
        ])
        .stdin(std::process::Stdio::null())
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .creation_flags(0x08000000)
        .status()
}

