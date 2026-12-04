use std::{
    env, fs,
    io::{self, Read, Write},
    path::{Path, PathBuf},
};

fn matches(path: &Path, bytes: &[u8]) -> io::Result<bool> {
    let mut file = match fs::File::open(path) {
        Ok(file) => file,
        Err(err) if err.kind() == io::ErrorKind::NotFound => return Ok(false),
        Err(err) => return Err(err),
    };
    if file.metadata()?.len() != bytes.len() as u64 {
        return Ok(false);
    }
    let mut buffer = [0; 65536];
    for chunk in bytes.chunks(buffer.len()) {
        file.read_exact(&mut buffer[..chunk.len()])?;
        if &buffer[..chunk.len()] != chunk {
            return Ok(false);
        }
    }
    Ok(true)
}

pub fn prepare() -> io::Result<PathBuf> {
    let local =
        env::var_os("LOCALAPPDATA").ok_or_else(|| io::Error::other("Missing LOCALAPPDATA"))?;
    let dir = PathBuf::from(local).join("TinyDrive/runtime/rclone-1.76.0-winfsp-2.2");
    fs::create_dir_all(&dir)?;
    let files: &[(&str, &[u8])] = &[
        ("rclone.exe", include_bytes!("../vendor/rclone.exe")),
        ("winfsp.msi", include_bytes!("../vendor/winfsp.msi")),
        (
            "rclone-license.txt",
            include_bytes!("../vendor/rclone-license.txt"),
        ),
        (
            "winfsp-license.txt",
            include_bytes!("../vendor/winfsp-license.txt"),
        ),
    ];
    for &(name, bytes) in files {
        let path = dir.join(name);
        if !matches(&path, bytes)? {
            let mut tmp = tempfile::NamedTempFile::new_in(&dir)?;
            tmp.write_all(bytes)?;
            if let Err(err) = tmp.persist(&path) {
                if !matches(&path, bytes)? {
                    return Err(err.error);
                }
            }
        }
    }
    Ok(dir)
}
