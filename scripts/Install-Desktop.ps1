$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
$sourceDesktop = Join-Path $repoRoot 'desktop'
$sourceAssets = Join-Path $repoRoot 'assets'
$destination = Join-Path $env:ProgramData 'DihantCloudPC'
$destAssets = Join-Path $destination 'assets'

New-Item -ItemType Directory -Path $destination -Force | Out-Null
New-Item -ItemType Directory -Path $destAssets -Force | Out-Null
Copy-Item (Join-Path $sourceDesktop '*') $destination -Recurse -Force
if (Test-Path $sourceAssets) {
    Copy-Item (Join-Path $sourceAssets '*') $destAssets -Recurse -Force
}

$desktopUser = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$acl = Get-Acl $destination
$rule = New-Object Security.AccessControl.FileSystemAccessRule($desktopUser, 'Modify', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
$acl.SetAccessRule($rule)
Set-Acl -Path $destination -AclObject $acl

$publicDesktop = [Environment]::GetFolderPath('CommonDesktopDirectory')
New-Item -ItemType Directory -Path $publicDesktop -Force | Out-Null
$shell = New-Object -ComObject WScript.Shell
$ps = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"

function New-DesktopShortcut {
    param([string]$Name, [string]$Target, [string]$Arguments, [string]$Desc)
    $s = $shell.CreateShortcut((Join-Path $publicDesktop ($Name + '.lnk')))
    $s.TargetPath = $Target
    $s.Arguments = $Arguments
    $s.WorkingDirectory = $destination
    $s.Description = $Desc
    $s.Save()
}

$launch = Join-Path $destination 'Launcher.ps1'
$liveScript = Join-Path $destination 'LiveWallpaper.ps1'

New-DesktopShortcut 'Dihant Cloud PC' $ps ('-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $launch + '"') 'Dihant Cloud PC - App Hub & Tools'
New-DesktopShortcut 'Toggle Live Wallpaper' $ps ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -TogglePause') 'Pause or resume live anime wallpaper'

@'
Dihant Cloud PC
Windows Server 2022 | RustDesk + Tailscale

- Open "Dihant Cloud PC" on the desktop to install apps on demand (100+ dev, media & system tools).
- Preinstalled on this machine: Git, 7-Zip, Chrome, Firefox, Edge, Python, Node.js, Visual Studio, PowerShell 7.
- Use D:\ Temporary Storage (149 GB SSD) for large downloads and builds.
- Live wallpaper automatically pauses when a window covers the desktop to save CPU & bandwidth.
- All session data is temporary: back up important files before the session ends.
'@ | Set-Content (Join-Path $publicDesktop 'Dihant Cloud PC - INFO.txt') -Encoding ASCII

# Static wallpaper setup (uses assets/wallpaper.jpg if present, otherwise generates branded Dihant fallback)
Add-Type -AssemblyName System.Drawing
$wallBmp = Join-Path $destination 'wallpaper.bmp'
$staticCandidate = $null
foreach ($name in @('wallpaper.jpg', 'wallpaper.jpeg', 'wallpaper.png', 'wallpaper.bmp')) {
    $p = Join-Path $destAssets $name
    if (Test-Path $p) { $staticCandidate = $p; break }
}

if ($staticCandidate) {
    try {
        $img = [System.Drawing.Image]::FromFile($staticCandidate)
        $bmp = New-Object System.Drawing.Bitmap($img)
        $bmp.Save($wallBmp, [System.Drawing.Imaging.ImageFormat]::Bmp)
        $bmp.Dispose()
        $img.Dispose()
        Write-Host "Loaded static wallpaper from $staticCandidate"
    } catch {
        Write-Warning "Could not convert $staticCandidate to BMP: $($_.Exception.Message)"
        $staticCandidate = $null
    }
}

if (-not $staticCandidate -or -not (Test-Path $wallBmp)) {
    $bmp = New-Object System.Drawing.Bitmap(1920, 1080)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::FromArgb(14, 18, 28))
    $accent = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(124, 198, 255))
    $font = New-Object System.Drawing.Font('Segoe UI', 68, [System.Drawing.FontStyle]::Bold)
    $small = New-Object System.Drawing.Font('Segoe UI', 24)
    $g.FillRectangle($accent, 120, 385, 8, 195)
    $g.DrawString('Dihant Cloud PC', $font, [System.Drawing.Brushes]::White, 160, 390)
    $g.DrawString('YOUR PERSONAL WORKSPACE  |  ON-DEMAND APP HUB', $small, $accent, 168, 515)
    $bmp.Save($wallBmp, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $g.Dispose(); $bmp.Dispose(); $accent.Dispose(); $font.Dispose(); $small.Dispose()
}

Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name Wallpaper -Value $wallBmp
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name WallpaperStyle -Value '10'
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name TileWallpaper -Value '0'

Add-Type @'
using System.Runtime.InteropServices;
public class DihantStaticWall {
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    public static extern bool SystemParametersInfo(int action, int param, string value, int flags);
}
'@
[DihantStaticWall]::SystemParametersInfo(20, 0, $wallBmp, 3) | Out-Null

# Live wallpaper preparation (only installs mpv if live-wallpaper.mp4 exists)
$liveVideo = Join-Path $destAssets 'live-wallpaper.mp4'
$mpvReady = $false
if (Test-Path $liveVideo) {
    $mpvExe = Join-Path $env:ProgramData 'chocolatey\lib\mpvio.install\tools\mpv.exe'
    if (-not (Test-Path $mpvExe)) {
        $cmd = Get-Command mpv.exe -ErrorAction SilentlyContinue
        if ($cmd) { $mpvExe = $cmd.Source }
    }
    if (-not (Test-Path $mpvExe)) {
        Write-Host 'Installing lightweight mpv player for live-wallpaper.mp4...'
        try {
            $choco = Get-Command choco.exe -ErrorAction Stop
            & $choco.Source install mpvio.install -y --no-progress --limit-output
            if ($LASTEXITCODE -in @(0, 1641, 3010)) {
                $mpvReady = $true
            } else {
                Write-Warning "mpvio.install returned code $LASTEXITCODE. Falling back to static wallpaper."
            }
        } catch {
            Write-Warning "Could not install mpv: $($_.Exception.Message). Falling back to static wallpaper."
        }
    } else {
        $mpvReady = $true
    }
}

$principal = New-ScheduledTaskPrincipal -UserId $desktopUser -LogonType Interactive -RunLevel Limited
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $desktopUser

$welcomeAction = New-ScheduledTaskAction -Execute $ps -Argument ('-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $launch + '"')
Register-ScheduledTask -TaskName 'DihantCloudWelcome' -Action $welcomeAction -Trigger $trigger -Principal $principal -Force | Out-Null
try { Start-ScheduledTask -TaskName 'DihantCloudWelcome' } catch { Write-Warning 'Open Dihant Cloud PC from the desktop after connecting.' }

if ($mpvReady -and (Test-Path $liveVideo)) {
    $wallAction = New-ScheduledTaskAction -Execute $ps -Argument ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '"')
    Register-ScheduledTask -TaskName 'DihantLiveWallpaper' -Action $wallAction -Trigger $trigger -Principal $principal -Force | Out-Null
    try { Start-ScheduledTask -TaskName 'DihantLiveWallpaper' } catch { Write-Warning 'Live wallpaper will start on desktop logon.' }
}

Write-Host 'Dihant Cloud PC desktop installed.'