$ErrorActionPreference = 'Stop'
$vendor = Join-Path $PSScriptRoot 'vendor'
$tempDir = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$null = New-Item -ItemType Directory -Path $tempDir
function DownloadVerified($url, $name, $digest) {
    $path = Join-Path $tempDir $name
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $path
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $digest) {
        throw "Checksum mismatch for $name"
    }
    return $path
}
try {
    $zip = DownloadVerified 'https://downloads.rclone.org/v1.76.0/rclone-v1.76.0-windows-amd64.zip' 'rclone.zip' '8b4fd2737ade4e70c057ef4a49deb7cffe94b0fb9d7587c189d149823f21a1dc'
    $msi = DownloadVerified 'https://github.com/winfsp/winfsp/releases/download/v2.2/winfsp-2.2.26323.msi' 'winfsp.msi' '36ce01f9eedbbe6842b7fb4bedc79d7d4f71983e8aceb6877b46a07b331c7e19'
    Expand-Archive -LiteralPath $zip -DestinationPath $tempDir
    Copy-Item (Join-Path $tempDir 'rclone-v1.76.0-windows-amd64/rclone.exe') $vendor -Force
    Copy-Item $msi $vendor -Force
} finally {
    [IO.Directory]::Delete($tempDir, $true)
}
