param(
    [Parameter(Mandatory = $true)][string]$Packages,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

$allowed = @(
    'vscode','cursoride','notepadplusplus','sublimetext4','neovim','vim','nano',
    'intellijidea-community','pycharm-community','webstorm','phpstorm','goland','clion-ide','datagrip','visualstudio2022community',
    'git','gh','lazygit','sublimemerge','poshgit','microsoft-windows-terminal','powershell-core',
    'docker-cli','kubernetes-cli','kubernetes-helm','terraform','azure-cli','awscli','jq','curl','wget','openssh','openssl',
    'python3','nodejs-lts','nvm','pnpm','golang','rustup.install','openjdk','dotnet-8.0-sdk-2xx','dotnet-9.0-sdk-1xx','cmake','ninja',
    'postman','insomnia-rest-api-client','dbeaver','sqlitebrowser.install','pgadmin4','psql','mysql.workbench','redis',
    'filezilla','winscp','putty','wireshark','nmap','openvpn',
    'googlechrome','firefox','brave','vivaldi','opera','tor-browser','telegram','discord','slack','thunderbird','zoom',
    '7zip','winrar','everything','wiztree','windirstat','totalcommander','winmerge','obsidian','notion','libreoffice-fresh',
    'sumatrapdf.install','keepassxc','bitwarden-cli','veracrypt','unigetui',
    'powertoys','sysinternals','sharex','greenshot','cpu-z.portable','crystaldiskinfo','rufus','autohotkey.portable',
    'vlc','mpvio.install','ffmpeg','yt-dlp','qbittorrent','obs-studio','handbrake.portable','audacity','spotify',
    'gimp','krita','inkscape','paint.net','blender','godot','godot-mono','unity-hub'
)

$ids = @($Packages.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)
if (-not $ids.Count) { throw 'No package IDs provided.' }
foreach ($id in $ids) {
    if ($allowed -notcontains $id) { throw "Package is not in the approved list: $id" }
}

$dir = Join-Path $env:LOCALAPPDATA 'DihantCloudPC'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$log = Join-Path $dir ('install-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt')
$mutex = New-Object System.Threading.Mutex($false, 'Global\DihantAppInstaller')
if (-not $mutex.WaitOne(0)) {
    Write-Host 'Another Dihant App Hub installation is already running.'
    if (-not $NoPause) { Read-Host 'Press Enter to close' }
    exit 1
}

function Deploy-BlenderMesa3D {
    Write-Host 'Deploying Mesa3D software OpenGL driver for Blender (no GPU workaround)...'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $sevenZip = Join-Path $env:ProgramFiles '7-Zip\7z.exe'
        if (-not (Test-Path $sevenZip)) { Write-Warning '7z.exe not found; skipping Mesa3D auto-fix.'; return }
        $blenderDirs = @(Get-ChildItem "$env:ProgramFiles\Blender Foundation" -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'blender.exe') })
        if (-not $blenderDirs.Count) { Write-Warning 'Blender directory not found; skipping Mesa3D auto-fix.'; return }
        $headers = @{ 'User-Agent' = 'DihantCloudPC-Mesa' }
        $rel = Invoke-RestMethod 'https://api.github.com/repos/pal1000/mesa-dist-win/releases/latest' -Headers $headers
        $asset = $rel.assets | Where-Object { $_.name -match '^mesa3d-.*-release-msvc\.7z$' } | Select-Object -First 1
        if (-not $asset) { Write-Warning 'Mesa3D MSVC release archive not found.'; return }
        $tmpDir = Join-Path $env:TEMP 'dihant-mesa'
        New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
        $archive = Join-Path $tmpDir $asset.name
        Invoke-WebRequest $asset.browser_download_url -OutFile $archive -Headers $headers
        & $sevenZip x $archive ("-o" + $tmpDir) -y | Out-Null
        $x64 = Join-Path $tmpDir 'x64'
        if (Test-Path $x64) {
            foreach ($bDir in $blenderDirs) {
                foreach ($dll in @('opengl32.dll', 'libgallium_wgl.dll', 'libglapi.dll')) {
                    $src = Join-Path $x64 $dll
                    if (Test-Path $src) { Copy-Item $src (Join-Path $bDir.FullName $dll) -Force }
                }
                Write-Host "Mesa3D OpenGL deployed to $($bDir.FullName)" -ForegroundColor Green
            }
        }
        Remove-Item $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    } catch {
        Write-Warning "Mesa3D auto-fix failed (Blender is still installed): $($_.Exception.Message)"
    }
}

try {
    Start-Transcript -Path $log | Out-Null
    $choco = Get-Command choco.exe -ErrorAction SilentlyContinue
    if (-not $choco) { throw 'Chocolatey is unavailable on this machine.' }
    $results = @()
    $total = $ids.Count
    $idx = 0
    foreach ($id in $ids) {
        $idx++
        Write-Host "`n[$idx/$total] Installing $id ..." -ForegroundColor Cyan
        & $choco.Source install $id -y --no-progress --limit-output --execution-timeout=1200
        $code = $LASTEXITCODE
        $ok = $code -in @(0, 1641, 3010)
        if ($id -eq 'blender' -and $ok) {
            Deploy-BlenderMesa3D
        }
        $results += [pscustomobject]@{ App = $id; Success = $ok; ExitCode = $code }
    }
    Write-Host "`n=== Installation Summary ===" -ForegroundColor Cyan
    $results | Format-Table -AutoSize | Out-Host
    Write-Host 'Done! Click Refresh in Dihant Cloud PC Launcher to update shortcuts.'
} catch {
    Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red
} finally {
    try { Stop-Transcript | Out-Null } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
}

if (-not $NoPause) { Read-Host 'Press Enter to close' }