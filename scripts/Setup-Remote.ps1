# Secrets are supplied only through the workflow environment.
$ErrorActionPreference='Stop'
if([string]::IsNullOrWhiteSpace($env:TS_KEY)){throw 'Missing repository secret TAILSCALE_AUTH_KEY.'}
if($env:RD_PASSWORD.Length -lt 12 -or $env:RD_PASSWORD -match '[\r\n]'){throw 'RUSTDESK_PASSWORD must have at least 12 characters and no line breaks.'}
Write-Host "::add-mask::$env:RD_PASSWORD"
$headers=@{ 'User-Agent'='DihantCloudPC-Setup' }
if($env:GH_TOKEN){$headers.Authorization="Bearer $env:GH_TOKEN"}
$choco=Get-Command choco.exe -ErrorAction Stop
& $choco.Source install tailscale -y --no-progress --limit-output
if($LASTEXITCODE -notin @(0,1641,3010)){throw "Tailscale install failed with code $LASTEXITCODE"}
$ts=Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
if(-not(Test-Path $ts)){throw 'Tailscale executable missing.'}
& $ts up "--authkey=$env:TS_KEY" --accept-dns=false "--hostname=dihant-$env:GITHUB_RUN_ID-$env:GITHUB_RUN_ATTEMPT"
if($LASTEXITCODE -ne 0){throw 'Tailscale authentication failed. Check the auth key, device approval and tailnet policy.'}
$ip=''
for($i=0;$i -lt 20;$i++){
    $ip=((& $ts ip -4) | Select-Object -First 1)
    if($ip -match '^100\.\d+\.\d+\.\d+$'){break}
    Start-Sleep -Seconds 3
}
if($ip -notmatch '^100\.\d+\.\d+\.\d+$'){throw 'No Tailscale IPv4 address was assigned.'}
"TAILSCALE_IP=$ip" | Out-File $env:GITHUB_ENV -Append -Encoding utf8
$release=Invoke-RestMethod 'https://api.github.com/repos/rustdesk/rustdesk/releases/tags/1.5.1' -Headers $headers
$asset=$release.assets | Where-Object {$_.name -match '^rustdesk-.*-x86_64\.exe$'} | Select-Object -First 1
if(-not $asset){throw 'No RustDesk Windows x64 EXE found in the official release.'}
$exe=Join-Path $env:TEMP 'rustdesk-setup.exe'
Invoke-WebRequest $asset.browser_download_url -OutFile $exe
if($asset.digest -and $asset.digest -like 'sha256:*'){
    $expected=$asset.digest.Substring(7)
    if((Get-FileHash $exe -Algorithm SHA256).Hash.ToLower() -ne $expected.ToLower()){throw 'RustDesk download checksum mismatch.'}
}else{Write-Warning 'Release API has no checksum digest; verify the official release before recording.'}
Write-Host "Installing RustDesk $($release.tag_name)"
Start-Process $exe -ArgumentList '--silent-install' | Out-Null
$rd=Join-Path $env:ProgramFiles 'RustDesk\rustdesk.exe'
for($i=0;$i -lt 48;$i++){
    if((Test-Path $rd) -and (Get-Service RustDesk -ErrorAction SilentlyContinue)){break}
    Start-Sleep -Seconds 5
}
if(-not(Test-Path $rd) -or -not(Get-Service RustDesk -ErrorAction SilentlyContinue)){throw 'RustDesk executable or service did not appear within four minutes.'}

function Invoke-RustDeskCli {
    param([Parameter(Mandatory=$true)][string[]]$Arguments)
    $start=New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName=$rd
    $start.UseShellExecute=$false
    $start.CreateNoWindow=$true
    $start.RedirectStandardOutput=$true
    $start.RedirectStandardError=$true
    foreach($argument in $Arguments){[void]$start.ArgumentList.Add($argument)}
    $process=New-Object System.Diagnostics.Process
    $process.StartInfo=$start
    try {
        if(-not $process.Start()){throw 'RustDesk CLI did not start.'}
        $stdoutTask=$process.StandardOutput.ReadToEndAsync()
        $stderrTask=$process.StandardError.ReadToEndAsync()
        if(-not $process.WaitForExit(20000)){
            $process.Kill($true)
            $process.WaitForExit()
            throw 'RustDesk CLI timed out after 20 seconds.'
        }
        $stdout=$stdoutTask.GetAwaiter().GetResult()
        $stderr=$stderrTask.GetAwaiter().GetResult()
        if($process.ExitCode -ne 0){throw "RustDesk CLI exited with code $($process.ExitCode)."}
        if(($stdout+$stderr) -match 'Installation and administrative privileges required|Settings are disabled|Failed to'){
            throw 'RustDesk CLI reported an error; check service readiness and administrator privileges.'
        }
        return $stdout.Trim()
    } finally {$process.Dispose()}
}

function Wait-DirectListener([int]$Seconds=35) {
    $deadline=(Get-Date).AddSeconds($Seconds)
    do {
        $listeners=@(Get-NetTCPConnection -LocalPort 21118 -State Listen -ErrorAction SilentlyContinue)
        foreach($listener in $listeners){
            $owner=Get-Process -Id $listener.OwningProcess -ErrorAction SilentlyContinue
            if($owner.ProcessName -eq 'rustdesk'){return $true}
        }
        Start-Sleep -Seconds 2
    } while((Get-Date) -lt $deadline)
    return $false
}

Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object {$_.DisplayName -match 'RustDesk'} | Disable-NetFirewallRule
Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue | Where-Object {$_.Program -like '*\RustDesk\rustdesk.exe'} | Get-NetFirewallRule | Where-Object {$_.Direction -eq 'Inbound'} | Disable-NetFirewallRule
Get-NetFirewallRule -DisplayName 'Dihant Cloud PC RustDesk Tailnet Only' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName 'Dihant Cloud PC RustDesk Tailnet Only' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 21118 -RemoteAddress '100.64.0.0/10' -Program $rd -Profile Any | Out-Null

$settings=[ordered]@{
    'custom-rendezvous-server'='127.0.0.1'
    'stop-service'='N'
    'approve-mode'='password'
    'verification-method'='use-permanent-password'
    'direct-access-port'='21118'
    'direct-server'='Y'
}
$ready=$false
for($attempt=1;$attempt -le 3;$attempt++){
    Write-Host "RustDesk configuration attempt $attempt/3"
    try {
        if((Get-Service RustDesk).Status -ne 'Running'){Start-Service RustDesk}
        $workerReady=$false
        for($i=0;$i -lt 20;$i++){
            $worker=Get-CimInstance Win32_Process -Filter "Name='rustdesk.exe'" | Where-Object {$_.CommandLine -match '(?:^|\s)--server(?:\s|$)'}
            if($worker){$workerReady=$true;break}
            Start-Sleep -Seconds 3
        }
        if(-not $workerReady){throw 'RustDesk service is running but its --server worker is missing.'}
        foreach($entry in $settings.GetEnumerator()){
            $null=Invoke-RustDeskCli -Arguments @('--option',$entry.Key,$entry.Value)
            Start-Sleep -Milliseconds 500
            $actual=Invoke-RustDeskCli -Arguments @('--option',$entry.Key)
            if($actual -ne $entry.Value){throw "RustDesk did not confirm option $($entry.Key)."}
            Write-Host "Verified option: $($entry.Key)"
        }
        $passwordResult=Invoke-RustDeskCli -Arguments @('--password',$env:RD_PASSWORD)
        if($passwordResult -notmatch '(?im)^Done!\s*$'){
            throw 'RustDesk did not acknowledge the permanent password. No access details will be advertised.'
        }
        $passwordResult=$null
        if(-not(Wait-DirectListener 35)){throw 'Settings were verified but the RustDesk listener has not started.'}
        Restart-Service RustDesk -Force
        Start-Sleep -Seconds 5
        if(-not(Wait-DirectListener 45)){throw 'RustDesk listener did not return after service restart.'}
        foreach($entry in $settings.GetEnumerator()){
            $actual=Invoke-RustDeskCli -Arguments @('--option',$entry.Key)
            if($actual -ne $entry.Value){throw "Option $($entry.Key) did not persist after restart."}
        }
        $ready=$true
        break
    } catch {
        Write-Warning $_.Exception.Message
        if($attempt -lt 3){
            Stop-Service RustDesk -Force -ErrorAction SilentlyContinue
            Get-Process rustdesk -ErrorAction SilentlyContinue | Stop-Process -Force
            Start-Sleep -Seconds 2
            Start-Service RustDesk
            Start-Sleep -Seconds 5
        }
    }
}
if(-not $ready){
    Write-Host 'Diagnostic summary (no passwords or full configuration files):'
    Get-CimInstance Win32_Service -Filter "Name='RustDesk'" | Select-Object Name,State,StartName,ProcessId | Format-Table
    Get-Process rustdesk -ErrorAction SilentlyContinue | Select-Object Id,SessionId,ProcessName | Format-Table
    $configFiles=@(
        "$env:WINDIR\ServiceProfiles\LocalService\AppData\Roaming\RustDesk\config\RustDesk2.toml",
        "$env:WINDIR\System32\config\systemprofile\AppData\Roaming\RustDesk\config\RustDesk2.toml",
        "$env:APPDATA\RustDesk\config\RustDesk2.toml"
    )
    foreach($file in $configFiles){
        Write-Host "Config exists: $(Test-Path $file) | $file"
        if(Test-Path $file){
            Get-Content $file | Where-Object {$_ -match '^\s*(direct-server|direct-access-port|stop-service|approve-mode|verification-method)\s*='} | ForEach-Object {Write-Host $_}
        }
    }
    throw 'RustDesk direct access was not verified. Send the last 40 lines of this step. Do not share secrets.'
}
Write-Host 'RustDesk direct-access listener is ready. Confirm login from your own PC.'
@"
## Dihant Cloud PC connection
- Windows Server 2022 / RustDesk $($release.tag_name)
- Tailscale address: **${ip}:21118**
- Password: the value you saved in **RUSTDESK_PASSWORD** (never printed).
- Connect your PC to the same tailnet. Tailnet access policy must allow TCP 21118.
- Use the direct address, not the RustDesk public ID. Public rendezvous is disabled.
- Download important files before cancelling the workflow.
"@ | Out-File $env:GITHUB_STEP_SUMMARY -Append -Encoding utf8