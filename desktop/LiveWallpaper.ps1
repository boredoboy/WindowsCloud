param(
    [switch]$TogglePause,
    [switch]$Stop
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$stateDir = Join-Path $env:LOCALAPPDATA 'DihantCloudPC'
New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
$pauseFlag = Join-Path $stateDir 'wallpaper.paused'
$stopFlag = Join-Path $stateDir 'wallpaper.stop'
$logFile = Join-Path $stateDir 'live-wallpaper.log'
$videoPath = Join-Path $root 'assets\live-wallpaper.mp4'
$wallBmp = Join-Path $root 'wallpaper.bmp'

function Write-WallLog([string]$Msg) {
    $line = '[' + (Get-Date -Format 'HH:mm:ss') + '] ' + $Msg
    Add-Content -Path $logFile -Value $line -ErrorAction SilentlyContinue
}

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class DihantWallpaperHost {
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr FindWindowEx(IntPtr hwndParent, IntPtr hwndChildAfter, string lpszClass, string lpszWindow);

    [DllImport("user32.dll")]
    public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam, uint fuFlags, uint uTimeout, out IntPtr lpdwResult);

    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool IsIconic(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool IsZoomed(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);

    [DllImport("user32.dll")]
    public static extern int GetSystemMetrics(int nIndex);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, string pvParam, uint fWinIni);

    [DllImport("user32.dll")]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);

    [DllImport("dwmapi.dll")]
    public static extern int DwmGetWindowAttribute(IntPtr hwnd, int dwAttribute, out int pvAttribute, int cbAttribute);

    public static void ApplyStatic(string path) {
        SystemParametersInfo(20, 0, path, 3);
    }

    public static void EnableAnimations() {
        SystemParametersInfo(0x1043, 0, new IntPtr(1), 3);
        SystemParametersInfo(0x103F, 0, new IntPtr(1), 3);
    }

    public static IntPtr GetWorkerW() {
        IntPtr progman = FindWindow("Progman", null);
        if (progman == IntPtr.Zero) return IntPtr.Zero;
        IntPtr result = IntPtr.Zero;
        SendMessageTimeout(progman, 0x052C, new IntPtr(0xD), new IntPtr(0x1), 0, 1000, out result);
        SendMessageTimeout(progman, 0x052C, IntPtr.Zero, IntPtr.Zero, 0, 1000, out result);
        IntPtr workerw = IntPtr.Zero;
        EnumWindows(delegate(IntPtr topHandle, IntPtr topParam) {
            IntPtr shellView = FindWindowEx(topHandle, IntPtr.Zero, "SHELLDLL_DefView", null);
            if (shellView != IntPtr.Zero) {
                workerw = FindWindowEx(IntPtr.Zero, topHandle, "WorkerW", null);
            }
            return true;
        }, IntPtr.Zero);
        return workerw;
    }

    public static bool IsDesktopCovered() {
        int screenW = GetSystemMetrics(0);
        int screenH = GetSystemMetrics(1);
        long screenArea = (long)screenW * (long)screenH;
        if (screenArea <= 0) return false;
        bool covered = false;
        EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
            if (!IsWindowVisible(hWnd) || IsIconic(hWnd)) return true;
            StringBuilder cls = new StringBuilder(128);
            GetClassName(hWnd, cls, cls.Capacity);
            string c = cls.ToString();
            if (c == "Progman" || c == "WorkerW" || c == "Shell_TrayWnd" || c == "Shell_SecondaryTrayWnd" || c == "NotifyIconOverflowWindow" || c == "ForegroundStaging" || c == "Windows.UI.Core.CoreWindow") {
                return true;
            }
            int cloaked = 0;
            try {
                if (DwmGetWindowAttribute(hWnd, 14, out cloaked, 4) == 0 && cloaked != 0) return true;
            } catch {}
            if (IsZoomed(hWnd)) {
                covered = true;
                return false;
            }
            RECT r;
            if (GetWindowRect(hWnd, out r)) {
                int left = Math.Max(0, r.Left);
                int top = Math.Max(0, r.Top);
                int right = Math.Min(screenW, r.Right);
                int bottom = Math.Min(screenH, r.Bottom);
                if (right > left && bottom > top) {
                    long area = (long)(right - left) * (long)(bottom - top);
                    if (area * 100 >= screenArea * 65) {
                        covered = true;
                        return false;
                    }
                }
            }
            return true;
        }, IntPtr.Zero);
        return covered;
    }
}
'@

function Restore-StaticWallpaper {
    if (Test-Path $wallBmp) {
        [DihantWallpaperHost]::ApplyStatic($wallBmp)
    }
}

if ($TogglePause) {
    if (Test-Path $pauseFlag) {
        Remove-Item $pauseFlag -Force -ErrorAction SilentlyContinue
    } else {
        Set-Content -Path $pauseFlag -Value 'paused' -Encoding ASCII
    }
    exit 0
}

if ($Stop) {
    Set-Content -Path $stopFlag -Value 'stop' -Encoding ASCII
    Start-Sleep -Milliseconds 600
    Get-Process mpv -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Restore-StaticWallpaper
    exit 0
}

$mutex = New-Object System.Threading.Mutex($false, 'Local\DihantLiveWallpaper')
if (-not $mutex.WaitOne(0)) { exit 0 }

try {
    Remove-Item $stopFlag -Force -ErrorAction SilentlyContinue
    if (-not (Test-Path $videoPath)) {
        Write-WallLog 'live-wallpaper.mp4 not found; using static wallpaper.'
        Restore-StaticWallpaper
        exit 0
    }

    $mpvExe = $null
    $candidates = @(
        (Join-Path $env:ProgramData 'chocolatey\lib\mpvio.install\tools\mpv.exe'),
        (Join-Path $env:ProgramData 'chocolatey\bin\mpv.exe')
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { $mpvExe = $c; break }
    }
    if (-not $mpvExe) {
        $cmd = Get-Command mpv.exe -ErrorAction SilentlyContinue
        if ($cmd) { $mpvExe = $cmd.Source }
    }
    if (-not $mpvExe) {
        Write-WallLog 'mpv.exe not found; using static wallpaper.'
        Restore-StaticWallpaper
        exit 0
    }

    function Acquire-WorkerW {
        [DihantWallpaperHost]::EnableAnimations()
        for ($i = 0; $i -lt 15; $i++) {
            $w = [DihantWallpaperHost]::GetWorkerW()
            if ($w -ne [IntPtr]::Zero) { return $w }
            Start-Sleep -Seconds 1
        }
        return [IntPtr]::Zero
    }

    function Start-MpvWorker([IntPtr]$Wid, [string]$Mode) {
        $voArgs = if ($Mode -eq 'direct3d') {
            @('--vo=direct3d', '--sws-scaler=fast-bilinear')
        } else {
            @('--vo=gpu', '--gpu-api=d3d11', '--gpu-context=d3d11', '--profile=fast')
        }
        $allArgs = @(
            ("--wid=" + $Wid.ToInt64()),
            '--no-config',
            '--loop-file=inf',
            '--no-audio',
            '--no-osc',
            '--no-osd-bar',
            '--osd-level=0',
            '--no-input-default-bindings',
            '--input-vo-keyboard=no',
            '--no-input-cursor',
            '--cursor-autohide=no',
            '--panscan=1.0',
            '--hwdec=no',
            '--vd-lavc-threads=2',
            '--priority=below-normal',
            '--keep-open=yes',
            '--input-ipc-server=\\.\pipe\dihant-mpv-wall',
            ('"' + $videoPath + '"')
        ) + $voArgs
        return Start-Process -FilePath $mpvExe -ArgumentList $allArgs -WindowStyle Hidden -PassThru
    }

    function Set-MpvPause([bool]$Pause) {
        $pipe = $null
        $writer = $null
        try {
            $pipe = New-Object System.IO.Pipes.NamedPipeClientStream('.', 'dihant-mpv-wall', [System.IO.Pipes.PipeDirection]::Out)
            $pipe.Connect(250)
            $writer = New-Object System.IO.StreamWriter($pipe, [System.Text.Encoding]::ASCII)
            $val = if ($Pause) { 'true' } else { 'false' }
            $writer.WriteLine("{`"command`":[`"set_property`",`"pause`",$val]}")
            $writer.Flush()
        } catch {
        } finally {
            if ($writer) { try { $writer.Dispose() } catch {} }
            if ($pipe) { try { $pipe.Dispose() } catch {} }
        }
    }

    $workerW = Acquire-WorkerW
    if ($workerW -eq [IntPtr]::Zero) {
        Write-WallLog 'WorkerW could not be spawned behind desktop icons; using static wallpaper fallback.'
        Restore-StaticWallpaper
        exit 0
    }

    $activeMode = 'd3d11'
    $proc = Start-MpvWorker $workerW $activeMode
    Start-Sleep -Seconds 3
    if ($proc.HasExited) {
        Write-WallLog "d3d11 mode exited ($($proc.ExitCode)); trying direct3d fallback."
        $activeMode = 'direct3d'
        $proc = Start-MpvWorker $workerW $activeMode
        Start-Sleep -Seconds 3
        if ($proc.HasExited) {
            Write-WallLog "direct3d mode also exited ($($proc.ExitCode)); using static wallpaper fallback."
            Restore-StaticWallpaper
            exit 0
        }
    }

    Write-WallLog "Live wallpaper running (mode=$activeMode, pid=$($proc.Id))."
    $lastPause = $null
    $restarts = 0
    $startTime = Get-Date

    while ($true) {
        if (Test-Path $stopFlag) {
            Remove-Item $stopFlag -Force -ErrorAction SilentlyContinue
            if ($proc -and -not $proc.HasExited) { $proc.Kill() }
            Restore-StaticWallpaper
            break
        }

        if ($proc.HasExited) {
            $uptime = ((Get-Date) - $startTime).TotalSeconds
            if ($uptime -ge 15 -and $restarts -lt 3) {
                $restarts++
                Write-WallLog "mpv exited after ${uptime}s (display change or Explorer restart); restarting ($restarts/3)."
                Start-Sleep -Seconds 2
                $workerW = Acquire-WorkerW
                if ($workerW -eq [IntPtr]::Zero) { Restore-StaticWallpaper; break }
                $startTime = Get-Date
                $proc = Start-MpvWorker $workerW $activeMode
                $lastPause = $null
                Start-Sleep -Seconds 3
                continue
            } else {
                Write-WallLog 'mpv stopped unexpectedly; restoring static wallpaper.'
                Restore-StaticWallpaper
                break
            }
        }

        $shouldPause = (Test-Path $pauseFlag) -or ([DihantWallpaperHost]::IsDesktopCovered())
        if ($shouldPause -ne $lastPause) {
            Set-MpvPause $shouldPause
            $lastPause = $shouldPause
        }

        Start-Sleep -Milliseconds 1500
    }
} finally {
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
}