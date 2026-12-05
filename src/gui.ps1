$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -AssemblyName System.Security
function ProtectUserSecret([string]$value){
    $bytes=[Text.Encoding]::Unicode.GetBytes($value)
    $sealed=[Security.Cryptography.ProtectedData]::Protect($bytes,$null,'CurrentUser')
    return [BitConverter]::ToString($sealed).Replace('-','')
}
function ReadUserSecret([string]$hex){
    $bytes=[byte[]]::new($hex.Length / 2)
    for($i=0;$i -lt $bytes.Length;$i++){
        $bytes[$i]=[Convert]::ToByte($hex.Substring(2*$i,2),16)
    }
    return [Text.Encoding]::Unicode.GetString([Security.Cryptography.ProtectedData]::Unprotect($bytes,$null,'CurrentUser'))
}
Add-Type -TypeDefinition $env:TINY_DRIVE_TASKBAR
[TinyDriveTaskbar]::Initialize()
[Windows.Forms.Application]::EnableVisualStyles()
$form=New-Object Windows.Forms.Form
$form.Text='Tiny Drive'
$form.Icon=[Drawing.Icon]::ExtractAssociatedIcon($env:TINY_DRIVE_EXE)
$form.Font=New-Object Drawing.Font('Malgun Gothic',10)
$form.ClientSize=New-Object Drawing.Size(604,431)
$form.BackColor=[Drawing.ColorTranslator]::FromHtml('#F8FAF8')
$form.ForeColor=[Drawing.ColorTranslator]::FromHtml('#193A33')
$form.FormBorderStyle='FixedDialog'
$form.MaximizeBox=$false
$form.StartPosition='CenterScreen'
$form.Add_HandleCreated({[TinyDriveTaskbar]::Apply($form.Handle,$env:TINY_DRIVE_EXE)})
function Control($kind,$x,$y,$w,$h,$caption) {
    $c=New-Object "Windows.Forms.$kind"
    $c.SetBounds($x,$y,$w,$h)
    $c.Text=$caption
    $form.Controls.Add($c)
    return $c
}
function Field($name,$x,$y,$width,$kind) {
    $caption=Control Label $x $y $width 23 $name
    $caption.Font=[Drawing.Font]::new('Malgun Gothic',9,[Drawing.FontStyle]::Bold)
    $inputControl=Control $kind $x ($y+25) $width 28 ''
    $inputControl.AccessibleName=$name
    return $inputControl
}
$brand=Control Label 0 0 604 78 'Tiny Drive'
$brand.Padding=[Windows.Forms.Padding]::new(28,0,0,0)
$brand.TextAlign='MiddleLeft'
$brand.Font=[Drawing.Font]::new('Segoe UI Semibold',23)
$brand.BackColor=[Drawing.ColorTranslator]::FromHtml('#173D37')
$brand.ForeColor=[Drawing.Color]::White
$proto=Field '연결 방식' 28 102 150 ComboBox
$proto.DropDownStyle='DropDownList'
$proto.Items.AddRange(@('WebDAV','Samba (SMB)'))
$proto.SelectedIndex=0
$address=Field '서버 주소' 196 102 380 TextBox
$hint=Control Label 196 158 380 22 '예: https://nas.example.com/dav/'
$hint.Font=[Drawing.Font]::new('Malgun Gothic',9)
$hint.ForeColor=[Drawing.ColorTranslator]::FromHtml('#526D64')
$proto.Add_SelectedIndexChanged({
    $hint.Text=if($proto.SelectedIndex -eq 1){'예: \\nas\share'}else{'예: https://nas.example.com/dav/'}
})
$rule=Control Panel 28 186 548 1 ''
$rule.BackColor=[Drawing.ColorTranslator]::FromHtml('#D6E1DA')
$letter=Field '드라이브 문자' 28 208 150 ComboBox
$letter.DropDownStyle='DropDownList'
foreach($n in 90..65){[void]$letter.Items.Add(([string][char]$n)+':')}
$letter.SelectedIndex=0
$name=Field '탐색기 표시 이름' 196 208 380 TextBox
$name.Text='Tiny Drive'
$status=Control Label 28 284 548 60 '연결할 서버 정보를 입력하세요.'
$status.Padding=[Windows.Forms.Padding]::new(14,0,14,0)
$status.TextAlign='MiddleLeft'
$status.BackColor=[Drawing.ColorTranslator]::FromHtml('#E6F0E9')
$status.AutoEllipsis=$true
$autoStart=Control CheckBox 28 364 260 42 'Windows 로그인 시 실행'
$startupDir=[Environment]::GetFolderPath([Environment+SpecialFolder]::Startup)
$startupLink=Join-Path $startupDir 'Tiny Drive.lnk'
$shortcutShell=New-Object -ComObject WScript.Shell
$shortcutTag='Tiny Drive - Windows sign-in'
function OwnStartupLink {
    if(![IO.File]::Exists($startupLink)){return $false}
    return $shortcutShell.CreateShortcut($startupLink).Description -ceq $shortcutTag
}
$autoStart.Checked=(OwnStartupLink) -and ($shortcutShell.CreateShortcut($startupLink).TargetPath -eq $env:TINY_DRIVE_EXE)
$autoStart.Add_Click({
    try{
        if([IO.File]::Exists($startupLink) -and !(OwnStartupLink)){
            throw '시작프로그램에 같은 이름의 다른 바로가기가 있습니다.'
        }
        if($autoStart.Checked){
            $null=[IO.Directory]::CreateDirectory($startupDir)
            $link=$shortcutShell.CreateShortcut($startupLink)
            $link.TargetPath=$env:TINY_DRIVE_EXE
            $link.IconLocation=$env:TINY_DRIVE_EXE+',0'
            $link.WorkingDirectory=[IO.Path]::GetDirectoryName($env:TINY_DRIVE_EXE)
            $link.Description=$shortcutTag
            $link.Save()
        }else{[IO.File]::Delete($startupLink)}
    }catch{$autoStart.Checked=!$autoStart.Checked;$status.Text=$_.Exception.Message}
})
$start=Control Button 315 364 134 42 '연결 시작'
$stop=Control Button 461 364 115 42 '정지'
foreach($button in @($start,$stop)){
    $button.FlatStyle='Flat'
    $button.Font=[Drawing.Font]::new('Malgun Gothic',10,[Drawing.FontStyle]::Bold)
}
$start.FlatAppearance.BorderSize=0
$start.BackColor=[Drawing.ColorTranslator]::FromHtml('#206453')
$start.ForeColor=[Drawing.Color]::White
$stop.FlatAppearance.BorderColor=[Drawing.ColorTranslator]::FromHtml('#BDCCC4')
$stop.BackColor=[Drawing.Color]::White
$form.AcceptButton=$start
$stop.Enabled=$false
$net=New-Object -ComObject WScript.Network
$shell=New-Object -ComObject Shell.Application
$script:active=$null
$script:child=$null
function LockFields($locked) {
    foreach($c in @($proto,$address,$letter,$name,$start)){ $c.Enabled=!$locked }
    $stop.Enabled=$locked
}
$dataDir=Join-Path $env:LOCALAPPDATA 'TinyDrive'
$null=[IO.Directory]::CreateDirectory($dataDir)
$stateFile=Join-Path $dataDir 'gui-state.json'
$script:resumeSecret=$null
$script:accounts=@{}
$script:session=$null
function AccountKey { $proto.Text+'|'+$address.Text.Trim().TrimEnd('/','\') }
function SaveState {
    $data=@{protocol=$proto.SelectedIndex;address=$address.Text.Trim();letter=$letter.Text;label=$name.Text;accounts=$script:accounts;session=$script:session;resume=$script:resumeSecret}
    $tmp=$stateFile+'.tmp'
    [IO.File]::WriteAllText($tmp,($data | ConvertTo-Json -Depth 5))
    if([IO.File]::Exists($stateFile)){[IO.File]::Replace($tmp,$stateFile,$stateFile+'.bak');[IO.File]::Delete($stateFile+'.bak')}
    else{[IO.File]::Move($tmp,$stateFile)}
}
function SmbMapped {
    $maps=$net.EnumNetworkDrives()
    for($i=0;$i -lt $maps.Count();$i+=2){
        if($maps.Item($i) -eq $letter.Text -and $maps.Item($i+1) -eq $address.Text.Trim()){return $true}
    }
    return $false
}
function Login {
    $dialog=[Windows.Forms.Form]::new()
    $dialog.Icon=$form.Icon
    $dialog.Text='서버 로그인'
    $dialog.StartPosition='CenterParent'
    $dialog.FormBorderStyle='FixedDialog'
    $dialog.MaximizeBox=$false
    $dialog.MinimizeBox=$false
    $dialog.Font=$form.Font
    $dialog.ClientSize=[Drawing.Size]::new(440,245)
    $form=$dialog
    $idBox=Field '아이디' 20 14 340 TextBox
    $pwBox=Field '비밀번호' 20 80 340 TextBox
    $pwBox.UseSystemPasswordChar=$true
    $idBox.Text=[string]$script:accounts[(AccountKey)]
    $resume=Control CheckBox 20 144 402 30 '앱 실행 시 자동 복원 (이 PC에 로그인 정보 저장)'
    $ok=Control Button 226 192 94 36 '연결'
    $cancel=Control Button 326 192 94 36 '취소'
    $ok.DialogResult='OK'
    $cancel.DialogResult='Cancel'
    $dialog.AcceptButton=$ok
    $dialog.CancelButton=$cancel
    if($idBox.Text){$dialog.ActiveControl=$pwBox}
    try{
        if($dialog.ShowDialog([Windows.Forms.Form]::ActiveForm) -eq 'OK'){
            return @{id=$idBox.Text;password=$pwBox.Text;resume=$resume.Checked}
        }
    }finally{$pwBox.Clear();$dialog.Dispose()}
}
function RestoreState {
    if(!(Test-Path -LiteralPath $stateFile)){return}
    $data=Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $proto.SelectedIndex=[int]$data.protocol
    $address.Text=$data.address
    $letter.SelectedItem=$data.letter
    $name.Text=$data.label
    foreach($prop in $data.accounts.psobject.Properties){$script:accounts[$prop.Name]=$prop.Value}
    $s=$data.session
    $script:resumeSecret=$data.resume
    if($s.type -eq 'SMB' -and (SmbMapped)){$script:active='SMB'}
    elseif($s.type -eq 'WebDAV'){
        $process=Get-Process -Id $s.process -ErrorAction SilentlyContinue
        if($process -and $process.ProcessName -eq 'rclone' -and $process.StartTime.ToUniversalTime().Ticks.ToString() -eq $s.ticks){
            $script:child=$process
            $script:port=$s.port
            $script:headers=@{Authorization=(ReadUserSecret $s.control)}
            $script:active='WebDAV'
        }
    }
    if($script:active){
        $script:session=$s
        LockFields $true
        $status.Text=if($script:active -eq 'WebDAV'){'드라이브 연결 중…'}else{'연결됨 · '+$letter.Text}
    }elseif($script:resumeSecret){
        $status.Text='이전 연결을 복원하는 중…'
        LockFields $true
        $form.Add_Shown({
            try{
                $profile=(ReadUserSecret $script:resumeSecret) | ConvertFrom-Json
                if($profile.key -cne (AccountKey) -or $profile.letter -ne $letter.Text){
                    throw '저장된 연결 설정이 변경되었습니다.'
                }
                ConnectDrive @{id=$profile.id;password=$profile.password;resume=$true}
            }catch{$status.Text=$_.Exception.Message}
        })
    }else{$status.Text='정지 상태';SaveState}
}
function HasWinFsp {
    foreach($key in @('HKLM:\SOFTWARE\WOW6432Node\WinFsp','HKLM:\SOFTWARE\WinFsp')){
        $dir=(Get-ItemProperty $key -Name InstallDir -ErrorAction SilentlyContinue).InstallDir
        if($dir -and (Test-Path -LiteralPath (Join-Path $dir 'bin\winfsp-x64.dll'))){return $true}
    }
    return $false
}
function EnsureWinFsp {
    if(HasWinFsp){return}
    $msi=Join-Path $env:TINY_DRIVE_RUNTIME 'winfsp.msi'
    $stream=[IO.File]::OpenRead($msi)
    $sha=[Security.Cryptography.SHA256]::Create()
    try{$digest=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')}
    finally{$sha.Dispose();$stream.Dispose()}
    if($digest -ne '36ce01f9eedbbe6842b7fb4bedc79d7d4f71983e8aceb6877b46a07b331c7e19'){
        throw '포함된 WinFsp 설치 파일을 확인할 수 없습니다. ZIP을 다시 압축 해제하세요.'
    }
    $status.Text='WinFsp 설치 중입니다. Windows 설치 창에서 진행하세요.'
    $form.Refresh()
    $installer=Start-Process -FilePath "$env:SystemRoot\System32\msiexec.exe" -ArgumentList ('/i "'+$msi+'" /norestart') -PassThru -Wait
    switch($installer.ExitCode){
        0 { }
        1602 { throw 'WinFsp 설치가 취소되었습니다.' }
        3010 { throw 'WinFsp 설치 완료. Windows를 다시 시작한 뒤 연결하세요.' }
        default { throw ("WinFsp 설치 오류 "+$installer.ExitCode) }
    }
    if(!(HasWinFsp)){throw 'WinFsp 런타임 설치를 완료한 뒤 다시 시도하세요.'}
}
function FreePort {
    $listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
    $listener.Start()
    try { $listener.LocalEndpoint.Port } finally { $listener.Stop() }
}
function Rc($method){
    Invoke-RestMethod -Method Post -Uri ("http://127.0.0.1:"+$script:port+'/'+$method) -Headers $script:headers -TimeoutSec 4
}
function StopDrive {
    if($script:active -eq 'SMB'){
        $maps=$net.EnumNetworkDrives()
        for($i=0;$i -lt $maps.Count();$i+=2){
            if($maps.Item($i) -eq $letter.Text -and $maps.Item($i+1) -eq $address.Text.Trim()){
                $net.RemoveNetworkDrive($letter.Text,$false,$false)
            }
        }
    } elseif($script:child -and !$script:child.HasExited){
        $stats=Rc 'vfs/stats'
        if($stats.diskCache.uploadsInProgress -or $stats.diskCache.uploadsQueued -or $stats.diskCache.erroredFiles){
            throw '업로드 대기 또는 오류가 있습니다. 파일을 닫고 전송 완료 후 다시 시도하세요.'
        }
        $null=Rc 'core/quit'
        if(!$script:child.WaitForExit(5000)){ throw '종료 중입니다. 잠시 후 다시 시도하세요.' }
    }
    $script:active=$null
    $script:child=$null
    LockFields $false
    $script:session=$null
    $script:resumeSecret=$null
    SaveState
    $status.Text='연결이 해제되었습니다.'
}
function ExistingDrive {
    $drive=[IO.DriveInfo]::GetDrives() | Where-Object Name -eq ($letter.Text+'\') | Select-Object -First 1
    if(!$drive){return}
    $maps=$net.EnumNetworkDrives()
    for($i=0;$i -lt $maps.Count();$i+=2){
        if($maps.Item($i) -eq $letter.Text){
            return @{kind='SMB';identity=$maps.Item($i+1);title=$maps.Item($i+1)}
        }
    }
    if($drive.IsReady -and $drive.DriveFormat -eq 'FUSE-rclone'){
        $expected=Join-Path $env:LOCALAPPDATA 'TinyDrive\runtime'
        $pattern='^"[^"]+"\s+mount\s+:webdav:\s+'+[regex]::Escape($letter.Text)+'\s+'
        $owned=@(Get-WmiObject Win32_Process -Filter "Name='rclone.exe'" | Where-Object {
            $_.ExecutablePath -and $_.ExecutablePath.StartsWith($expected+'\',[StringComparison]::OrdinalIgnoreCase) -and $_.CommandLine -match $pattern
        })
        if($owned.Count -eq 1){
            $proc=Get-Process -Id $owned[0].ProcessId
            return @{kind='WebDAV';identity=($proc.Id.ToString()+'/'+$proc.StartTime.Ticks);process=$proc;title=$drive.VolumeLabel}
        }
    }
    throw '이 문자는 로컬 디스크 또는 다른 앱이 관리하는 드라이브입니다. 다른 문자를 선택하세요.'
}
function ReleaseExisting($existing){
    if(!$existing){return}
    $current=ExistingDrive
    if(!$current -or $current.kind -ne $existing.kind -or $current.identity -ne $existing.identity){
        throw '기존 연결이 변경되었습니다. 다시 시작하세요.'
    }
    if($script:active){StopDrive}
    elseif($current.kind -eq 'SMB'){$net.RemoveNetworkDrive($letter.Text,$false,$false)}
    else{
        # Old versions could leave a mount running without saving its control token.
        $current.process.Kill()
        if(!$current.process.WaitForExit(5000)){throw '기존 연결 종료를 기다리는 중입니다.'}
    }
    for($i=0;$i -lt 30;$i++){
        if([IO.DriveInfo]::GetDrives().Name -notcontains ($letter.Text+'\')){return}
        Start-Sleep -Milliseconds 100
    }
    throw '드라이브 문자가 아직 사용 중입니다. 잠시 후 다시 시도하세요.'
}
function RememberResume($login){
    $script:resumeSecret=$null
    if($login.resume){
        $profile=@{key=(AccountKey);letter=$letter.Text;id=$login.id;password=$login.password}
        $script:resumeSecret=ProtectUserSecret ($profile | ConvertTo-Json -Compress)
    }
}
function ConnectDrive($login){
    $automatic=$null -ne $login
    try{
        $target=$address.Text.Trim()
        $label=$name.Text.Trim()
        if(!$label -or $label.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0){throw '유효한 드라이브 표시 이름을 입력하세요.'}
        $existing=ExistingDrive
        if($existing){
            if($automatic){throw '자동 복원할 문자가 이미 사용 중입니다. 다른 연결은 유지했습니다.'}
            $message="$($letter.Text) $($existing.title) 연결을 종료하고 새로 연결할까요?"
            if(!$script:active -and $existing.kind -eq 'WebDAV'){
                $message+="`n`n이전 버전의 연결 기록이 없어 강제 종료가 필요합니다. 열린 파일을 닫고 업로드가 끝났는지 확인하세요. 전송 중인 변경 사항이 손실될 수 있습니다."
            }
            if([Windows.Forms.MessageBox]::Show($form,$message,'기존 연결 교체','YesNo','Warning','Button2') -ne 'Yes'){return}
        }
        if($proto.SelectedIndex -eq 1){
            if($target -notmatch '^\\\\[^\\/]+\\[^\\/]+'){throw '주소를 \\서버\공유 형식으로 입력하세요.'}
            if(!$automatic){$login=Login}
            if(!$login){return}
            if($existing){
                $used=[IO.DriveInfo]::GetDrives().Name
                $testDrive=90..68 | ForEach-Object {([string][char]$_)+':'} | Where-Object {$used -notcontains ($_+'\')} | Select-Object -First 1
                if(!$testDrive){throw '새 연결을 확인할 임시 드라이브 문자가 없습니다.'}
                if($login.id){$net.MapNetworkDrive($testDrive,$target,$false,$login.id,$login.password)}
                else{$net.MapNetworkDrive($testDrive,$target,$false)}
                $net.RemoveNetworkDrive($testDrive,$false,$false)
                ReleaseExisting $existing
            }
            if($login.id){$net.MapNetworkDrive($letter.Text,$target,$false,$login.id,$login.password)}
            else{$net.MapNetworkDrive($letter.Text,$target,$false)}
            $script:active='SMB'
            $script:accounts[(AccountKey)]=$login.id
            $script:session=@{type='SMB'}
            RememberResume $login
            SaveState
            LockFields $true
            $status.Text='연결됨 · '+$letter.Text
            $item=$shell.NameSpace(17).ParseName($letter.Text)
            $item.Name=$label
        }else{
            $uri=$target -as [uri]
            if(!$uri.IsAbsoluteUri -or $uri.Scheme -notin 'http','https' -or !$uri.Host -or $uri.UserInfo -or $uri.Query -or $uri.Fragment){throw 'WebDAV 폴더의 http 또는 https 주소를 입력하세요.'}
            if(!$automatic){$login=Login}
            if(!$login){return}
            $prepare=[Diagnostics.ProcessStartInfo]::new($env:TINY_DRIVE_EXE,'--prepare-runtime')
            $prepare.UseShellExecute=$false
            $prepare.CreateNoWindow=$true
            $prepare.RedirectStandardOutput=$true
            $prepare.StandardOutputEncoding=[Text.Encoding]::UTF8
            $proc=[Diagnostics.Process]::Start($prepare)
            $env:TINY_DRIVE_RUNTIME=$proc.StandardOutput.ReadToEnd().TrimEnd()
            $proc.WaitForExit()
            if($proc.ExitCode){throw '내장 구성 요소를 준비하지 못했습니다.'}
            $exe=Join-Path $env:TINY_DRIVE_RUNTIME 'rclone.exe'
            EnsureWinFsp
            $newPort=FreePort
            $token=[Guid]::NewGuid().ToString('N')
            $auth=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('tiny:'+ $token))
            $newHeaders=@{Authorization='Basic '+$auth}
            $psi=[Diagnostics.ProcessStartInfo]::new()
            $psi.FileName=$exe
            $psi.UseShellExecute=$false
            $psi.CreateNoWindow=$true
            $psi.EnvironmentVariables['RCLONE_WEBDAV_URL']=$uri.AbsoluteUri
            $psi.EnvironmentVariables['RCLONE_WEBDAV_VENDOR']='other'
            $psi.EnvironmentVariables['RCLONE_WEBDAV_USER']=$login.id
            if($login.id){
                $psi.Arguments='obscure -'
                $psi.RedirectStandardInput=$true
                $psi.RedirectStandardOutput=$true
                $ob=[Diagnostics.Process]::Start($psi)
                $bytes=[Text.Encoding]::UTF8.GetBytes($login.password)
                $ob.StandardInput.BaseStream.Write($bytes,0,$bytes.Length)
                $ob.StandardInput.Close()
                $secret=$ob.StandardOutput.ReadToEnd().TrimEnd()
                $ob.WaitForExit()
                if($ob.ExitCode){throw '인증 정보를 준비하지 못했습니다.'}
                $psi.EnvironmentVariables['RCLONE_WEBDAV_PASS']=$secret
                $psi.RedirectStandardInput=$false
                $psi.RedirectStandardOutput=$false
            }
            $psi.Arguments='lsf :webdav: --max-depth 1 --retries 1 --timeout 10s --contimeout 5s'
            $psi.RedirectStandardOutput=$true
            $psi.RedirectStandardError=$true
            $probe=[Diagnostics.Process]::Start($psi)
            $errorText=$probe.StandardError.ReadToEndAsync()
            $drain=$probe.StandardOutput.BaseStream.CopyToAsync([IO.Stream]::Null)
            if(!$probe.WaitForExit(20000)){$probe.Kill();throw '서버 응답 시간이 초과되었습니다.'}
            $drain.GetAwaiter().GetResult() | Out-Null
            if($probe.ExitCode){
                $detail=$errorText.GetAwaiter().GetResult()
                if($detail -match '\b405\b|Method Not Allowed'){throw 'HTTP 405 · 서버가 이 경로에서 WebDAV 폴더 조회를 허용하지 않습니다. WebDAV 주소와 포트를 확인하세요.'}
                if($detail -match '\b401\b|Unauthorized'){throw 'HTTP 401 · 인증에 실패했습니다. 계정 정보를 확인하세요.'}
                if($detail -match '\b403\b|Forbidden'){throw 'HTTP 403 · 서버가 이 계정의 폴더 접근을 거부했습니다.'}
                if($detail -match '\b404\b|Not Found'){throw 'HTTP 404 · WebDAV 폴더 경로를 찾을 수 없습니다.'}
                throw 'WebDAV 폴더 조회에 실패했습니다. 서버 주소와 연결 상태를 확인하세요.'
            }
            $psi.RedirectStandardError=$false
            $psi.RedirectStandardOutput=$false
            $psi.EnvironmentVariables['RCLONE_RC_USER']='tiny'
            $psi.EnvironmentVariables['RCLONE_RC_PASS']=$token
            $psi.Arguments='mount :webdav: '+$letter.Text+' --volname "'+$label+'" --vfs-cache-mode writes --rc --rc-addr 127.0.0.1:'+$newPort
            $protectedControl=ProtectUserSecret $newHeaders.Authorization
            ReleaseExisting $existing
            $script:port=$newPort
            $script:headers=$newHeaders
            $script:child=[Diagnostics.Process]::Start($psi)
            $script:active='WebDAV'
            $script:session=@{type='WebDAV';process=$script:child.Id;ticks=$script:child.StartTime.ToUniversalTime().Ticks.ToString();port=$script:port;control=$protectedControl;account=$login.id}
            LockFields $true
            RememberResume $login
            SaveState
            $status.Text='드라이브 연결 중…'
        }
    }catch{$status.Text=$_.Exception.Message}
}
$start.Add_Click({ConnectDrive $null})
$stop.Add_Click({try{StopDrive}catch{$status.Text=$_.Exception.Message}})
$timer=New-Object Windows.Forms.Timer
$timer.Interval=700
$timer.Add_Tick({
    if($showRequest.WaitOne(0)){ShowMainWindow}
    if($script:active -eq 'WebDAV'){
        if($script:child.HasExited){
            $status.Text='마운트가 종료되었습니다. WinFsp 설치와 주소, 계정을 확인하세요. 종료 코드 '+$script:child.ExitCode
            $script:active=$null
            $script:child=$null
            $script:session=$null
            SaveState
            LockFields ([bool]$script:resumeSecret)
        }elseif($status.Text -eq '드라이브 연결 중…' -and [IO.DriveInfo]::GetDrives().Name -contains ($letter.Text+'\')){
            $script:accounts[(AccountKey)]=$script:session.account
            SaveState
            $status.Text='연결됨 · '+$letter.Text+'  '+$name.Text
        }
    }
})
function ShowMainWindow {
    $form.Show()
    if($form.WindowState -eq 'Minimized'){$form.WindowState='Normal'}
    $activeDialog=[Windows.Forms.Form]::ActiveForm
    if($activeDialog -and $activeDialog.Modal){$activeDialog.Activate()}else{$form.Activate()}
}
$showRequest=[Threading.EventWaitHandle]::new($false,'AutoReset','Local\TinyDrive.ShowWindow')
$mutex=[Threading.Mutex]::new($false,'Local\TinyDrive.ConnectionManager')
try{$owns=$mutex.WaitOne(0)}catch [Threading.AbandonedMutexException]{$owns=$true}
if(!$owns){[void]$showRequest.Set();$showRequest.Dispose();$mutex.Dispose();return}
$tray=[Windows.Forms.NotifyIcon]::new()
$menu=[Windows.Forms.ContextMenuStrip]::new()
try{
    $tray.Icon=$form.Icon
    $tray.Text='Tiny Drive'
    $openItem=$menu.Items.Add('열기')
    $exitItem=$menu.Items.Add('종료')
    $openItem.Add_Click({ShowMainWindow})
    $exitItem.Add_Click({$script:exitRequested=$true;$form.Close()})
    $tray.ContextMenuStrip=$menu
    $tray.Add_MouseClick({param($sender,$click)
        if($click.Button -eq 'Left'){ShowMainWindow}
    })
    $tray.Visible=$true
    RestoreState
    $form.Add_FormClosing({param($sender,$eventArgs)
        try{SaveState}catch{
            $status.Text=$_.Exception.Message
            if($eventArgs.CloseReason -eq 'UserClosing'){
                $eventArgs.Cancel=$true
                $script:exitRequested=$false
                ShowMainWindow
                return
            }
        }
        if($eventArgs.CloseReason -eq 'UserClosing' -and !$script:exitRequested){
            $eventArgs.Cancel=$true
            $form.Hide()
        }
    })
    $timer.Start()
    [Windows.Forms.Application]::Run($form)
}finally{
    $timer.Stop()
    $tray.Visible=$false
    $tray.Dispose()
    $menu.Dispose()
    $showRequest.Dispose()
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}


