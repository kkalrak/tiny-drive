mod gui;
mod runtime;

use std::{
    env,
    error::Error,
    io::Write,
    process::{Command, ExitCode, Stdio},
};
use url::Url;

const USAGE: &str = "tiny-drive [gui] (open GUI)\ntiny-drive webdav DRIVE URL [USER]\ntiny-drive list URL [USER]\ntiny-drive smb DRIVE \\\\SERVER\\SHARE [USER]\ntiny-drive disconnect DRIVE (SMB only; use Ctrl+C for WebDAV)";

fn drive(value: &str) -> Result<String, Box<dyn Error>> {
    let letter = value.strip_suffix(':').unwrap_or(value);
    if letter.len() != 1 || !letter.as_bytes()[0].is_ascii_alphabetic() {
        return Err("Expected a drive letter such as Z:".into());
    }
    Ok(format!("{}:", letter.to_ascii_uppercase()))
}

fn webdav(
    address: &str,
    user: Option<&String>,
    mount: Option<String>,
) -> Result<Command, Box<dyn Error>> {
    let url = Url::parse(address)?;
    if !matches!(url.scheme(), "http" | "https")
        || url.host().is_none()
        || !url.username().is_empty()
        || url.password().is_some()
        || url.query().is_some()
        || url.fragment().is_some()
    {
        return Err(
            "Expected an HTTP(S) WebDAV folder URL without embedded credentials, query or fragment"
                .into(),
        );
    }
    let rclone = runtime::prepare()?.join("rclone.exe");
    let mut cmd = Command::new(&rclone);
    if let Some(letter) = mount {
        cmd.args([
            "mount",
            ":webdav:",
            &letter,
            "--network-mode",
            "--vfs-cache-mode",
            "writes",
        ]);
    } else {
        cmd.args(["lsf", ":webdav:"]);
    }
    cmd.args(["--webdav-url", url.as_str(), "--webdav-vendor", "other"]);
    if let Some(name) = user {
        let password = rpassword::prompt_password("WebDAV password: ")?;
        let mut child = Command::new(&rclone)
            .args(["obscure", "-"])
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .spawn()?;
        child
            .stdin
            .take()
            .ok_or("Missing password pipe")?
            .write_all(password.as_bytes())?;
        let output = child.wait_with_output()?;
        if !output.status.success() {
            return Err("rclone obscure failed".into());
        }
        cmd.env("RCLONE_WEBDAV_USER", name).env(
            "RCLONE_WEBDAV_PASS",
            String::from_utf8(output.stdout)?.trim_end(),
        );
    }
    Ok(cmd)
}

fn run() -> Result<ExitCode, Box<dyn Error>> {
    let args: Vec<_> = env::args().skip(1).collect();
    let mut cmd = match args.first().map(String::as_str) {
        None | Some("gui") if args.len() <= 1 || args.as_slice() == ["gui", "--interactive"] => {
            return Ok(if gui::launch()?.success() {
                ExitCode::SUCCESS
            } else {
                ExitCode::FAILURE
            });
        }
        Some("--prepare-runtime") if args.len() == 1 => {
            println!("{}", runtime::prepare()?.display());
            return Ok(ExitCode::SUCCESS);
        }
        Some("webdav") if matches!(args.len(), 3 | 4) => {
            webdav(&args[2], args.get(3), Some(drive(&args[1])?))?
        }
        Some("list") if matches!(args.len(), 2 | 3) => webdav(&args[1], args.get(2), None)?,
        Some("smb") if matches!(args.len(), 3 | 4) => {
            let path = &args[2];
            let mut parts = path
                .strip_prefix(r"\\")
                .ok_or("Expected a UNC share path")?
                .split('\\');
            if parts.next().unwrap_or("").is_empty() || parts.next().unwrap_or("").is_empty() {
                return Err("Expected a server and share name".into());
            }
            let mut cmd = Command::new("net.exe");
            cmd.args(["use", &drive(&args[1])?, path]);
            if let Some(user) = args.get(3) {
                cmd.args(["*", &format!("/user:{user}")]);
            }
            cmd.arg("/persistent:no");
            cmd
        }
        Some("disconnect") if args.len() == 2 => {
            let mut cmd = Command::new("net.exe");
            cmd.args(["use", &drive(&args[1])?, "/delete"]);
            cmd
        }
        Some("--help") => {
            println!("{USAGE}");
            return Ok(ExitCode::SUCCESS);
        }
        _ => return Err(USAGE.into()),
    };
    let status = cmd
        .status()
        .map_err(|err| format!("Cannot start {:?}: {err}", cmd.get_program()))?;
    Ok(if status.success() {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    })
}

fn main() -> ExitCode {
    run().unwrap_or_else(|err| {
        eprintln!("{err}");
        ExitCode::FAILURE
    })
}
