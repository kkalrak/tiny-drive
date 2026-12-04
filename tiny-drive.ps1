[CmdletBinding(DefaultParameterSetName='Connect')]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Za-z]:?$')]
    [string]$Drive,

    [Parameter(Mandatory, ParameterSetName='Connect')]
    [ValidateSet('WebDAV', 'SMB')]
    [string]$Protocol,

    [Parameter(Mandatory, ParameterSetName='Connect')]
    [string]$Address,

    [Parameter(ParameterSetName='Connect')]
    [string]$UserName,

    [Parameter(Mandatory, ParameterSetName='Disconnect')]
    [switch]$Disconnect
)

$letter = $Drive.Substring(0, 1).ToUpperInvariant() + ':'
if ($Disconnect) {
    & net.exe use $letter /delete
    exit $LASTEXITCODE
}

if ($Protocol -eq 'WebDAV') {
    $uri = $Address -as [uri]
    if (!$uri.IsAbsoluteUri -or $uri.Scheme -notin 'https', 'http' -or
        $uri.UserInfo -or $uri.Query -or $uri.Fragment) {
        throw 'Enter an HTTP or HTTPS WebDAV folder URL without credentials, query, or fragment.'
    }
    $server = $uri.Host
    if ($uri.Scheme -eq 'https') { $server += '@SSL' }
    if (!$uri.IsDefaultPort) { $server += '@' + $uri.Port }
    $path = [uri]::UnescapeDataString($uri.AbsolutePath).Trim('/').Replace('/', '\')
    $remote = "\\$server\DavWWWRoot"
    if ($path) { $remote += "\$path" }
} else {
    if ($Address -notmatch '^\\\\[^\\/]+\\[^\\/]+(?:\\.*)?$') {
        throw 'Enter an SMB share path such as \\server\share.'
    }
    $remote = $Address
}

$netArgs = @('use', $letter, $remote)
if ($UserName) { $netArgs += @('*', "/user:$UserName") }
$netArgs += '/persistent:no'
& net.exe @netArgs
exit $LASTEXITCODE
