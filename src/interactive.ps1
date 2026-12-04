# Explorer resolves network mappings in its interactive, non-elevated logon session.
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=[Security.Principal.WindowsPrincipal]::new($identity)
if($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){
    $scheduler=New-Object -ComObject Schedule.Service
    $scheduler.Connect()
    $folder=$scheduler.GetFolder('\')
    $task=$scheduler.NewTask(0)
    $task.Principal.UserId=$identity.Name
    $task.Principal.LogonType=3
    $task.Principal.RunLevel=0
    $task.Settings.DisallowStartIfOnBatteries=$false
    $task.Settings.StopIfGoingOnBatteries=$false
    $task.Settings.ExecutionTimeLimit='PT0S'
    $action=$task.Actions.Create(0)
    $action.Path=$env:TINY_DRIVE_EXE
    $action.Arguments='gui --interactive'
    $taskName='TinyDrive-Launch-'+[guid]::NewGuid().ToString('N')
    $registered=$folder.RegisterTaskDefinition($taskName,$task,2,$identity.Name,$null,3)
    try{$null=$registered.Run($null)}finally{$folder.DeleteTask($taskName,0)}
    return
}
