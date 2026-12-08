param([string]$Page = 'Apps')
# Windows PowerShell 5.1 / WinForms
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$root = $PSScriptRoot
$stateDir = Join-Path $env:LOCALAPPDATA 'DihantCloudPC'
New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
$liveScript = Join-Path $root 'LiveWallpaper.ps1'

function Show-Message([string]$Text) {
    [System.Windows.Forms.MessageBox]::Show($Text, 'Dihant Cloud PC') | Out-Null
}

$bgDark = [System.Drawing.Color]::FromArgb(14, 18, 28)
$panelDark = [System.Drawing.Color]::FromArgb(22, 29, 42)
$inputDark = [System.Drawing.Color]::FromArgb(30, 39, 56)
$accent = [System.Drawing.Color]::FromArgb(124, 198, 255)
$btnText = [System.Drawing.Color]::FromArgb(12, 18, 28)
$muted = [System.Drawing.Color]::FromArgb(165, 178, 196)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Dihant Cloud PC | Workspace Hub'
$form.Size = New-Object System.Drawing.Size(960, 650)
$form.MinimumSize = New-Object System.Drawing.Size(760, 520)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 10)
$form.BackColor = $bgDark
$form.ForeColor = [System.Drawing.Color]::WhiteSmoke

function Add-Button($Parent, [string]$Text, [int]$X, [int]$Y, [int]$W, [int]$H, [scriptblock]$Action, [bool]$Ghost = $false) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.SetBounds($X, $Y, $W, $H)
    $b.FlatStyle = 'Flat'
    if ($Ghost) {
        $b.BackColor = $inputDark
        $b.ForeColor = [System.Drawing.Color]::WhiteSmoke
        $b.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(62, 76, 102)
    } else {
        $b.BackColor = $accent
        $b.ForeColor = $btnText
        $b.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
        $b.FlatAppearance.BorderSize = 0
    }
    $b.Add_Click($Action)
    $Parent.Controls.Add($b)
    return $b
}

function Add-Label($Parent, [string]$Text, [int]$X, [int]$Y, [int]$W, [int]$H = 24) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $Text
    $l.SetBounds($X, $Y, $W, $H)
    $Parent.Controls.Add($l)
    return $l
}

$headerPanel = New-Object System.Windows.Forms.Panel
$headerPanel.Dock = 'Top'
$headerPanel.Height = 76
$headerPanel.BackColor = $bgDark
$form.Controls.Add($headerPanel)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'Dihant Cloud PC'
$title.Font = New-Object System.Drawing.Font('Segoe UI', 21, [System.Drawing.FontStyle]::Bold)
$title.ForeColor = $accent
$title.SetBounds(18, 8, 450, 38)
$headerPanel.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.SetBounds(20, 48, 900, 22)
$subtitle.ForeColor = $muted
$subtitle.Text = 'Windows Server 2022  |  16 GB RAM  |  On-Demand App Hub (109 apps) & Live Wallpaper'
$headerPanel.Controls.Add($subtitle)

$footerPanel = New-Object System.Windows.Forms.Panel
$footerPanel.Dock = 'Bottom'
$footerPanel.Height = 48
$footerPanel.BackColor = $bgDark
$form.Controls.Add($footerPanel)

Add-Button $footerPanel 'Pause/Resume Wallpaper' 18 6 195 34 {
    if (Test-Path $liveScript) {
        Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -TogglePause') -WindowStyle Hidden
    }
} $true | Out-Null

Add-Button $footerPanel 'Open Downloads' 223 6 145 34 {
    Start-Process explorer.exe (Join-Path $env:USERPROFILE 'Downloads')
} $true | Out-Null

Add-Button $footerPanel 'Open D:\ Temp' 378 6 135 34 {
    Start-Process explorer.exe 'D:\'
} $true | Out-Null

$fWarn = Add-Label $footerPanel 'Temporary session | Save files before timeout' 525 12 400 22
$fWarn.ForeColor = $muted

$tabs = New-Object System.Windows.Forms.TabControl
$tabs.Dock = 'Fill'
$form.Controls.Add($tabs)

$headerPanel.BringToFront()
$footerPanel.BringToFront()
$tabs.BringToFront()

function New-Tab([string]$Name) {
    $tab = New-Object System.Windows.Forms.TabPage
    $tab.Text = $Name
    $tab.BackColor = $panelDark
    $tab.ForeColor = [System.Drawing.Color]::WhiteSmoke
    $tab.Padding = New-Object System.Windows.Forms.Padding(8)
    $tabs.TabPages.Add($tab)
    return $tab
}

$appTab = New-Tab 'App Hub (109)'
$launchTab = New-Tab 'Quick Launch & Folders'
$wallTab = New-Tab 'Wallpaper & System'

# === APP CATALOG ===
$catalog = @(
    @{Id='vscode';Name='Visual Studio Code';Cat='IDEs & Editors';Desc='Modern code editor with extensions'},
    @{Id='cursoride';Name='Cursor IDE';Cat='IDEs & Editors';Desc='AI-powered code editor'},
    @{Id='notepadplusplus';Name='Notepad++';Cat='IDEs & Editors';Desc='Fast lightweight text & code editor'},
    @{Id='sublimetext4';Name='Sublime Text 4';Cat='IDEs & Editors';Desc='Fast cross-platform text editor'},
    @{Id='neovim';Name='Neovim';Cat='IDEs & Editors';Desc='Hyperextensible Vim-based editor'},
    @{Id='vim';Name='Vim';Cat='IDEs & Editors';Desc='Classic modal text editor'},
    @{Id='nano';Name='GNU Nano';Cat='IDEs & Editors';Desc='Simple CLI text editor'},
    @{Id='intellijidea-community';Name='IntelliJ IDEA Community';Cat='IDEs & Editors';Desc='Java & Kotlin IDE (large)'},
    @{Id='pycharm-community';Name='PyCharm Community';Cat='IDEs & Editors';Desc='Python IDE by JetBrains (large)'},
    @{Id='webstorm';Name='WebStorm';Cat='IDEs & Editors';Desc='JavaScript & TypeScript IDE (trial/license)'},
    @{Id='phpstorm';Name='PhpStorm';Cat='IDEs & Editors';Desc='PHP IDE by JetBrains (trial/license)'},
    @{Id='goland';Name='GoLand';Cat='IDEs & Editors';Desc='Go IDE by JetBrains (trial/license)'},
    @{Id='clion-ide';Name='CLion';Cat='IDEs & Editors';Desc='C/C++ IDE by JetBrains (trial/license)'},
    @{Id='datagrip';Name='DataGrip';Cat='IDEs & Editors';Desc='Database IDE by JetBrains (trial/license)'},
    @{Id='visualstudio2022community';Name='Visual Studio 2022 Community';Cat='IDEs & Editors';Desc='Full Microsoft IDE (very large)'},

    @{Id='git';Name='Git';Cat='Git & DevOps';Desc='Distributed version control (already on runner)'},
    @{Id='gh';Name='GitHub CLI';Cat='Git & DevOps';Desc='Official GitHub command line tool'},
    @{Id='lazygit';Name='Lazygit';Cat='Git & DevOps';Desc='Terminal UI for Git'},
    @{Id='sublimemerge';Name='Sublime Merge';Cat='Git & DevOps';Desc='Fast Git GUI client'},
    @{Id='poshgit';Name='Posh-Git';Cat='Git & DevOps';Desc='PowerShell Git status prompt'},
    @{Id='microsoft-windows-terminal';Name='Windows Terminal';Cat='Git & DevOps';Desc='Modern tabbed terminal'},
    @{Id='powershell-core';Name='PowerShell 7';Cat='Git & DevOps';Desc='Latest cross-platform PowerShell'},
    @{Id='docker-cli';Name='Docker CLI';Cat='Git & DevOps';Desc='Docker client (for remote/daemon)'},
    @{Id='kubernetes-cli';Name='kubectl';Cat='Git & DevOps';Desc='Kubernetes CLI'},
    @{Id='kubernetes-helm';Name='Helm';Cat='Git & DevOps';Desc='Kubernetes package manager'},
    @{Id='terraform';Name='Terraform';Cat='Git & DevOps';Desc='Infrastructure as Code CLI'},
    @{Id='azure-cli';Name='Azure CLI';Cat='Git & DevOps';Desc='Microsoft Azure command line'},
    @{Id='awscli';Name='AWS CLI';Cat='Git & DevOps';Desc='Amazon Web Services CLI'},
    @{Id='jq';Name='jq';Cat='Git & DevOps';Desc='Command-line JSON processor'},
    @{Id='curl';Name='cURL';Cat='Git & DevOps';Desc='Data transfer CLI tool'},
    @{Id='wget';Name='GNU Wget';Cat='Git & DevOps';Desc='Command-line file downloader'},
    @{Id='openssh';Name='OpenSSH';Cat='Git & DevOps';Desc='SSH client & keygen tools'},
    @{Id='openssl';Name='OpenSSL';Cat='Git & DevOps';Desc='TLS/SSL & cryptography toolkit'},

    @{Id='python3';Name='Python 3';Cat='Languages & SDKs';Desc='Python interpreter & pip'},
    @{Id='nodejs-lts';Name='Node.js LTS';Cat='Languages & SDKs';Desc='JavaScript runtime & npm'},
    @{Id='nvm';Name='NVM for Windows';Cat='Languages & SDKs';Desc='Node.js version manager'},
    @{Id='pnpm';Name='pnpm';Cat='Languages & SDKs';Desc='Fast disk-efficient JS package manager'},
    @{Id='golang';Name='Go (Golang)';Cat='Languages & SDKs';Desc='Go compiler & tools'},
    @{Id='rustup.install';Name='Rustup + Cargo';Cat='Languages & SDKs';Desc='Rust toolchain installer'},
    @{Id='openjdk';Name='OpenJDK';Cat='Languages & SDKs';Desc='Open-source Java Development Kit'},
    @{Id='dotnet-8.0-sdk-2xx';Name='.NET 8 SDK';Cat='Languages & SDKs';Desc='.NET 8 LTS software development kit'},
    @{Id='dotnet-9.0-sdk-1xx';Name='.NET 9 SDK';Cat='Languages & SDKs';Desc='.NET 9 software development kit'},
    @{Id='cmake';Name='CMake';Cat='Languages & SDKs';Desc='Cross-platform C/C++ build system'},
    @{Id='ninja';Name='Ninja';Cat='Languages & SDKs';Desc='Small fast build system'},

    @{Id='postman';Name='Postman';Cat='API & Databases';Desc='API testing & collaboration platform'},
    @{Id='insomnia-rest-api-client';Name='Insomnia';Cat='API & Databases';Desc='REST & GraphQL API client'},
    @{Id='dbeaver';Name='DBeaver';Cat='API & Databases';Desc='Universal SQL database GUI'},
    @{Id='sqlitebrowser.install';Name='DB Browser for SQLite';Cat='API & Databases';Desc='Visual SQLite database manager'},
    @{Id='pgadmin4';Name='pgAdmin 4';Cat='API & Databases';Desc='PostgreSQL administration GUI'},
    @{Id='psql';Name='PostgreSQL CLI (psql)';Cat='API & Databases';Desc='PostgreSQL client & tools'},
    @{Id='mysql.workbench';Name='MySQL Workbench';Cat='API & Databases';Desc='MySQL visual database design & SQL'},
    @{Id='redis';Name='Redis';Cat='API & Databases';Desc='In-memory key-value store & CLI'},
    @{Id='filezilla';Name='FileZilla';Cat='API & Databases';Desc='FTP / FTPS / SFTP client'},
    @{Id='winscp';Name='WinSCP';Cat='API & Databases';Desc='SFTP, FTP & SCP file manager'},
    @{Id='putty';Name='PuTTY';Cat='API & Databases';Desc='Lightweight SSH & Telnet client'},
    @{Id='wireshark';Name='Wireshark';Cat='API & Databases';Desc='Network protocol packet analyzer'},
    @{Id='nmap';Name='Nmap';Cat='API & Databases';Desc='Network security scanner'},
    @{Id='openvpn';Name='OpenVPN';Cat='API & Databases';Desc='Open-source VPN client'},

    @{Id='googlechrome';Name='Google Chrome';Cat='Browsers & Comms';Desc='Web browser (already on runner)'},
    @{Id='firefox';Name='Mozilla Firefox';Cat='Browsers & Comms';Desc='Open-source browser (already on runner)'},
    @{Id='brave';Name='Brave Browser';Cat='Browsers & Comms';Desc='Chromium browser with built-in adblock'},
    @{Id='vivaldi';Name='Vivaldi Browser';Cat='Browsers & Comms';Desc='Highly customizable power browser'},
    @{Id='opera';Name='Opera Browser';Cat='Browsers & Comms';Desc='Feature-rich web browser'},
    @{Id='tor-browser';Name='Tor Browser';Cat='Browsers & Comms';Desc='Privacy-focused onion browser'},
    @{Id='telegram';Name='Telegram Desktop';Cat='Browsers & Comms';Desc='Fast cloud messenger'},
    @{Id='discord';Name='Discord';Cat='Browsers & Comms';Desc='Voice, video & community chat'},
    @{Id='slack';Name='Slack';Cat='Browsers & Comms';Desc='Team workspace messenger'},
    @{Id='thunderbird';Name='Mozilla Thunderbird';Cat='Browsers & Comms';Desc='Email & calendar client'},
    @{Id='zoom';Name='Zoom Workplace';Cat='Browsers & Comms';Desc='Video conferencing client'},

    @{Id='7zip';Name='7-Zip';Cat='Files & Productivity';Desc='Fast open-source archiver'},
    @{Id='winrar';Name='WinRAR';Cat='Files & Productivity';Desc='Classic RAR/ZIP archiver'},
    @{Id='everything';Name='Everything Search';Cat='Files & Productivity';Desc='Instant file search by name'},
    @{Id='wiztree';Name='WizTree';Cat='Files & Productivity';Desc='Ultra-fast disk space analyzer'},
    @{Id='windirstat';Name='WinDirStat';Cat='Files & Productivity';Desc='Visual disk usage treemap'},
    @{Id='totalcommander';Name='Total Commander';Cat='Files & Productivity';Desc='Dual-pane file manager'},
    @{Id='winmerge';Name='WinMerge';Cat='Files & Productivity';Desc='Visual file & folder diff tool'},
    @{Id='obsidian';Name='Obsidian';Cat='Files & Productivity';Desc='Markdown knowledge base & notes'},
    @{Id='notion';Name='Notion';Cat='Files & Productivity';Desc='All-in-one notes & docs workspace'},
    @{Id='libreoffice-fresh';Name='LibreOffice';Cat='Files & Productivity';Desc='Free office suite (large download)'},
    @{Id='sumatrapdf.install';Name='SumatraPDF';Cat='Files & Productivity';Desc='Instant lightweight PDF/EPUB reader'},
    @{Id='keepassxc';Name='KeePassXC';Cat='Files & Productivity';Desc='Offline password manager'},
    @{Id='bitwarden-cli';Name='Bitwarden CLI';Cat='Files & Productivity';Desc='Bitwarden vault command-line tool'},
    @{Id='veracrypt';Name='VeraCrypt';Cat='Files & Productivity';Desc='Disk & container encryption'},
    @{Id='unigetui';Name='UniGetUI';Cat='Files & Productivity';Desc='GUI for Chocolatey, Winget & Scoop'},

    @{Id='powertoys';Name='Microsoft PowerToys';Cat='System & Utilities';Desc='Windows power-user utilities'},
    @{Id='sysinternals';Name='Sysinternals Suite';Cat='System & Utilities';Desc='Process Explorer, Autoruns, TCPView'},
    @{Id='sharex';Name='ShareX';Cat='System & Utilities';Desc='Advanced screenshot & screen capture'},
    @{Id='greenshot';Name='Greenshot';Cat='System & Utilities';Desc='Lightweight screenshot tool'},
    @{Id='cpu-z.portable';Name='CPU-Z';Cat='System & Utilities';Desc='CPU & hardware info viewer'},
    @{Id='crystaldiskinfo';Name='CrystalDiskInfo';Cat='System & Utilities';Desc='Disk health & SMART monitor'},
    @{Id='rufus';Name='Rufus';Cat='System & Utilities';Desc='Bootable USB drive creator'},
    @{Id='autohotkey.portable';Name='AutoHotkey';Cat='System & Utilities';Desc='Windows automation scripting'},

    @{Id='vlc';Name='VLC Media Player';Cat='Media & 3D';Desc='Plays any video or audio format'},
    @{Id='mpvio.install';Name='mpv Player';Cat='Media & 3D';Desc='Minimalist high-quality player'},
    @{Id='ffmpeg';Name='FFmpeg';Cat='Media & 3D';Desc='Audio/video converter CLI'},
    @{Id='yt-dlp';Name='yt-dlp';Cat='Media & 3D';Desc='Media downloader from 1000+ sites'},
    @{Id='qbittorrent';Name='qBittorrent';Cat='Media & 3D';Desc='Clean open-source torrent client'},
    @{Id='obs-studio';Name='OBS Studio';Cat='Media & 3D';Desc='Screen recording & streaming'},
    @{Id='handbrake.portable';Name='HandBrake';Cat='Media & 3D';Desc='Video transcoder GUI'},
    @{Id='audacity';Name='Audacity';Cat='Media & 3D';Desc='Audio editor & recorder'},
    @{Id='spotify';Name='Spotify';Cat='Media & 3D';Desc='Music streaming desktop client'},
    @{Id='gimp';Name='GIMP';Cat='Media & 3D';Desc='Free image editor (Photoshop alt)'},
    @{Id='krita';Name='Krita';Cat='Media & 3D';Desc='Digital painting & anime illustration'},
    @{Id='inkscape';Name='Inkscape';Cat='Media & 3D';Desc='Vector graphics & SVG editor'},
    @{Id='paint.net';Name='Paint.NET';Cat='Media & 3D';Desc='Fast lightweight layer image editor'},
    @{Id='blender';Name='Blender (+ Mesa3D OpenGL)';Cat='Media & 3D';Desc='3D suite with auto CPU OpenGL fix'},
    @{Id='godot';Name='Godot Engine';Cat='Media & 3D';Desc='Lightweight 2D/3D game engine'},
    @{Id='godot-mono';Name='Godot Engine (.NET)';Cat='Media & 3D';Desc='Godot with C# support'},
    @{Id='unity-hub';Name='Unity Hub';Cat='Media & 3D';Desc='Unity manager (Editor is 5-15GB)'}
)

$script:selectedIds = New-Object 'System.Collections.Generic.HashSet[string]'
$script:installedIds = New-Object 'System.Collections.Generic.HashSet[string]'
$script:visibleCatalog = @()
$script:suppressCheck = $false

function Refresh-InstalledState {
    $script:installedIds.Clear()
    $chocoLib = Join-Path $env:ProgramData 'chocolatey\lib'
    if (Test-Path $chocoLib) {
        Get-ChildItem $chocoLib -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            [void]$script:installedIds.Add($_.Name.ToLower())
        }
    }
    $checksMap = @{
        'git' = 'git.exe'; '7zip' = 'C:\Program Files\7-Zip\7z.exe';
        'googlechrome' = 'C:\Program Files\Google\Chrome\Application\chrome.exe';
        'firefox' = 'C:\Program Files\Mozilla Firefox\firefox.exe';
        'python3' = 'python.exe'; 'nodejs-lts' = 'node.exe'; 'cmake' = 'cmake.exe';
        'powershell-core' = 'pwsh.exe'; 'vscode' = 'code.cmd'; 'curl' = 'curl.exe'
    }
    foreach ($k in $checksMap.Keys) {
        $target = $checksMap[$k]
        if ($target.Contains('\')) {
            if (Test-Path $target) { [void]$script:installedIds.Add($k) }
        } else {
            if (Get-Command $target -ErrorAction SilentlyContinue) { [void]$script:installedIds.Add($k) }
        }
    }
}

# === TAB 1: APP HUB (100% Dock-based layout) ===
$appTop = New-Object System.Windows.Forms.Panel
$appTop.Dock = 'Top'
$appTop.Height = 44
$appTop.BackColor = $panelDark
$appTab.Controls.Add($appTop)

Add-Label $appTop 'Search:' 8 10 58
$appSearch = New-Object System.Windows.Forms.TextBox
$appSearch.SetBounds(70, 7, 250, 28)
$appSearch.BackColor = $inputDark
$appSearch.ForeColor = [System.Drawing.Color]::WhiteSmoke
$appTop.Controls.Add($appSearch)

Add-Label $appTop 'Category:' 334 10 72
$catBox = New-Object System.Windows.Forms.ComboBox
$catBox.SetBounds(410, 7, 210, 28)
$catBox.DropDownStyle = 'DropDownList'
$catBox.BackColor = $inputDark
$catBox.ForeColor = [System.Drawing.Color]::WhiteSmoke
[void]$catBox.Items.Add('All Categories')
$cats = $catalog | ForEach-Object { $_.Cat } | Select-Object -Unique
foreach ($c in $cats) { [void]$catBox.Items.Add($c) }
$catBox.SelectedIndex = 0
$appTop.Controls.Add($catBox)

$selectedCountLabel = Add-Label $appTop 'Selected: 0 apps' 635 10 190
$selectedCountLabel.ForeColor = $accent

$appBottom = New-Object System.Windows.Forms.Panel
$appBottom.Dock = 'Bottom'
$appBottom.Height = 56
$appBottom.BackColor = $panelDark
$appTab.Controls.Add($appBottom)

$script:installerProcess = $null
Add-Button $appBottom 'Install Selected Apps' 8 10 220 38 {
    if ($script:installerProcess -and -not $script:installerProcess.HasExited) {
        Show-Message 'An installation is already running. Wait for its window to finish.'
        return
    }
    if (-not $script:selectedIds.Count) {
        Show-Message 'Select at least one app or click a Quick Pack.'
        return
    }
    $ids = @($script:selectedIds)
    try {
        $installer = Join-Path $root 'Install-Apps.ps1'
        $arg = '-NoProfile -ExecutionPolicy Bypass -File "' + $installer + '" -Packages "' + ($ids -join ',') + '"'
        $script:installerProcess = Start-Process powershell.exe -ArgumentList $arg -Verb RunAs -PassThru
        Show-Message "Installing $($ids.Count) app(s) in a separate window. When finished, click Refresh Status."
    } catch {
        Show-Message ('Installation failed to start: ' + $_.Exception.Message)
    }
} | Out-Null

Add-Button $appBottom 'Refresh Status' 238 10 140 38 {
    Refresh-InstalledState
    Refresh-AppList
} $true | Out-Null

Add-Button $appBottom 'Open Install Logs' 388 10 155 38 {
    Start-Process explorer.exe $stateDir
} $true | Out-Null

$hintLbl = Add-Label $appBottom 'Blender auto-deploys Mesa3D OpenGL. Unity Editor is 5-15GB.' 555 10 360 36
$hintLbl.ForeColor = $muted
$hintLbl.Font = New-Object System.Drawing.Font('Segoe UI', 8.5)

$packPanel = New-Object System.Windows.Forms.Panel
$packPanel.Dock = 'Right'
$packPanel.Width = 248
$packPanel.BackColor = $bgDark
$packPanel.AutoScroll = $true
$appTab.Controls.Add($packPanel)

$pHead = Add-Label $packPanel 'QUICK PACKS' 12 10 220
$pHead.ForeColor = $accent
$pHead.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)

$packs = [ordered]@{
    'Starter Pack' = @('vscode','winrar','telegram','everything','notepadplusplus','microsoft-windows-terminal')
    'Web & JS Dev' = @('vscode','nodejs-lts','pnpm','postman','dbeaver','microsoft-windows-terminal','gh')
    'Python & Data' = @('pycharm-community','vscode','dbeaver','sqlitebrowser.install','postman','python3')
    'Backend & DevOps' = @('vscode','golang','rustup.install','docker-cli','kubernetes-cli','terraform','postman','winscp','putty')
    'SysAdmin & Net' = @('winscp','putty','wireshark','nmap','wiztree','everything','sysinternals','notepadplusplus')
    'Media & 3D' = @('blender','gimp','krita','inkscape','vlc','ffmpeg','obs-studio','audacity','yt-dlp')
    'Privacy & Comms' = @('telegram','discord','brave','tor-browser','keepassxc','veracrypt')
}

$py = 40
foreach ($packName in $packs.Keys) {
    $currentPackName = $packName
    Add-Button $packPanel ('+ ' + $currentPackName) 12 $py 216 32 ({
        foreach ($pid in $packs[$currentPackName]) { [void]$script:selectedIds.Add($pid) }
        Refresh-AppList
    }.GetNewClosure()) $true | Out-Null
    $py += 38
}

Add-Button $packPanel 'Clear Selection' 12 ($py + 6) 216 32 {
    $script:selectedIds.Clear()
    Refresh-AppList
} $true | Out-Null

$appList = New-Object System.Windows.Forms.CheckedListBox
$appList.Dock = 'Fill'
$appList.IntegralHeight = $false
$appList.CheckOnClick = $true
$appList.BackColor = $bgDark
$appList.ForeColor = [System.Drawing.Color]::WhiteSmoke
$appList.BorderStyle = 'FixedSingle'
$appList.Font = New-Object System.Drawing.Font('Segoe UI', 10)
$appTab.Controls.Add($appList)

$appTop.BringToFront()
$appBottom.BringToFront()
$packPanel.BringToFront()
$appList.BringToFront()

function Refresh-AppList {
    $script:suppressCheck = $true
    $appList.BeginUpdate()
    $appList.Items.Clear()
    $term = $appSearch.Text.Trim()
    $cat = [string]$catBox.SelectedItem
    $script:visibleCatalog = @($catalog | Where-Object {
        ($cat -eq 'All Categories' -or $_.Cat -eq $cat) -and
        ($term -eq '' -or $_.Name.IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or $_.Id.IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or $_.Desc.IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -ge 0)
    })
    foreach ($app in $script:visibleCatalog) {
        $tag = if ($script:installedIds.Contains($app.Id.ToLower())) { '[Installed] ' } else { '' }
        $line = "$tag$($app.Name)  -  $($app.Desc)  ($($app.Id))"
        $idx = $appList.Items.Add($line)
        if ($script:selectedIds.Contains($app.Id)) {
            $appList.SetItemChecked($idx, $true)
        }
    }
    $appList.EndUpdate()
    $script:suppressCheck = $false
    $selectedCountLabel.Text = "Selected: $($script:selectedIds.Count) apps"
}

$appList.Add_ItemCheck({
    param($sender, $e)
    if ($script:suppressCheck) { return }
    $app = $script:visibleCatalog[$e.Index]
    if ($e.NewValue -eq [System.Windows.Forms.CheckState]::Checked) {
        [void]$script:selectedIds.Add($app.Id)
    } else {
        [void]$script:selectedIds.Remove($app.Id)
    }
    $selectedCountLabel.Text = "Selected: $($script:selectedIds.Count) apps"
})

$appSearch.Add_TextChanged({ Refresh-AppList })
$catBox.Add_SelectedIndexChanged({ Refresh-AppList })

# === TAB 2: QUICK LAUNCH & FOLDERS ===
$qTop = New-Object System.Windows.Forms.Panel
$qTop.Dock = 'Top'
$qTop.Height = 44
$qTop.BackColor = $panelDark
$launchTab.Controls.Add($qTop)

Add-Label $qTop 'Search apps & folders:' 8 10 160
$quickSearch = New-Object System.Windows.Forms.TextBox
$quickSearch.SetBounds(175, 7, 450, 28)
$quickSearch.BackColor = $inputDark
$quickSearch.ForeColor = [System.Drawing.Color]::WhiteSmoke
$qTop.Controls.Add($quickSearch)

$qBottom = New-Object System.Windows.Forms.Panel
$qBottom.Dock = 'Bottom'
$qBottom.Height = 52
$qBottom.BackColor = $panelDark
$launchTab.Controls.Add($qBottom)

$quickList = New-Object System.Windows.Forms.ListBox
$quickList.Dock = 'Fill'
$quickList.IntegralHeight = $false
$quickList.BackColor = $bgDark
$quickList.ForeColor = [System.Drawing.Color]::WhiteSmoke
$quickList.Font = New-Object System.Drawing.Font('Segoe UI', 11)
$launchTab.Controls.Add($quickList)

$qTop.BringToFront()
$qBottom.BringToFront()
$quickList.BringToFront()

$script:quickItems = New-Object System.Collections.Generic.List[object]
function Add-QuickItem([string]$Name, [string]$Target) {
    $script:quickItems.Add([pscustomobject]@{ Name = $Name; Target = $Target })
}
function Build-QuickItems {
    $script:quickItems.Clear()
    Add-QuickItem 'Folder - Downloads' (Join-Path $env:USERPROFILE 'Downloads')
    Add-QuickItem 'Folder - Desktop' ([Environment]::GetFolderPath('Desktop'))
    Add-QuickItem 'Folder - Temporary Storage (D:\)' 'D:\'
    Add-QuickItem 'Folder - DihantCloudPC Assets' (Join-Path $root 'assets')
    Add-QuickItem 'Folder - Install Logs' $stateDir
    Add-QuickItem 'Tool - PowerShell 7 (pwsh)' 'pwsh.exe'
    Add-QuickItem 'Tool - Task Manager' "$env:WINDIR\System32\taskmgr.exe"
    Add-QuickItem 'Tool - File Explorer' "$env:WINDIR\explorer.exe"
    $seen = @{}
    foreach ($menu in @([Environment]::GetFolderPath('CommonStartMenu'), [Environment]::GetFolderPath('StartMenu'))) {
        Get-ChildItem $menu -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
            if (-not $seen.ContainsKey($_.BaseName)) {
                Add-QuickItem ("App - " + $_.BaseName) $_.FullName
                $seen[$_.BaseName] = $true
            }
        }
    }
}

$script:quickFiltered = @()
function Refresh-QuickList {
    $quickList.Items.Clear()
    $t = $quickSearch.Text.Trim()
    $script:quickFiltered = @($script:quickItems | Where-Object { $t -eq '' -or $_.Name.IndexOf($t, [StringComparison]::OrdinalIgnoreCase) -ge 0 })
    foreach ($i in $script:quickFiltered) { [void]$quickList.Items.Add($i.Name) }
    if ($quickList.Items.Count -gt 0) { $quickList.SelectedIndex = 0 }
}
function Open-QuickSelected {
    if ($quickList.SelectedIndex -lt 0) { return }
    $i = $script:quickFiltered[$quickList.SelectedIndex]
    try { Start-Process $i.Target } catch { Show-Message $_.Exception.Message }
}

$quickSearch.Add_TextChanged({ Refresh-QuickList })
$quickList.Add_DoubleClick({ Open-QuickSelected })
$quickList.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { Open-QuickSelected; $e.Handled = $true } })
$quickSearch.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { Open-QuickSelected; $e.SuppressKeyPress = $true } })

Add-Button $qBottom 'Open Selected' 8 8 170 36 { Open-QuickSelected } | Out-Null
Add-Button $qBottom 'Rescan Shortcuts' 190 8 170 36 { Build-QuickItems; Refresh-QuickList } $true | Out-Null

# === TAB 3: WALLPAPER & SYSTEM ===
$wTop = New-Object System.Windows.Forms.Panel
$wTop.Dock = 'Top'
$wTop.Height = 200
$wTop.BackColor = $panelDark
$wallTab.Controls.Add($wTop)

$wHead = Add-Label $wTop 'Live & Static Wallpaper Controls' 12 10 450 28
$wHead.Font = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
$wHead.ForeColor = $accent

Add-Label $wTop 'Live wallpaper (assets/live-wallpaper.mp4) automatically pauses whenever any window covers the desktop.' 12 44 850 24

Add-Button $wTop 'Pause / Resume Live' 12 80 195 38 {
    if (Test-Path $liveScript) {
        Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -TogglePause') -WindowStyle Hidden
    }
} | Out-Null

Add-Button $wTop 'Start / Restart Live' 220 80 195 38 {
    if (Test-Path $liveScript) {
        Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -Stop') -WindowStyle Hidden -Wait
        Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '"') -WindowStyle Hidden
    }
} $true | Out-Null

Add-Button $wTop 'Switch to Static JPG' 428 80 195 38 {
    if (Test-Path $liveScript) {
        Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -Stop') -WindowStyle Hidden
    }
} $true | Out-Null

Add-Button $wTop 'Pick Custom Video/Image from PC...' 12 134 290 38 {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = 'Wallpaper Media (*.mp4;*.jpg;*.jpeg;*.png;*.bmp)|*.mp4;*.jpg;*.jpeg;*.png;*.bmp'
    if ($dlg.ShowDialog() -eq 'OK') {
        $ext = [IO.Path]::GetExtension($dlg.FileName).ToLower()
        $assetsDir = Join-Path $root 'assets'
        New-Item -ItemType Directory -Path $assetsDir -Force | Out-Null
        if ($ext -eq '.mp4') {
            if (Test-Path $liveScript) { Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -Stop') -WindowStyle Hidden -Wait }
            Copy-Item $dlg.FileName (Join-Path $assetsDir 'live-wallpaper.mp4') -Force
            Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '"') -WindowStyle Hidden
            Show-Message 'Custom live wallpaper started!'
        } else {
            if (Test-Path $liveScript) { Start-Process powershell.exe -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $liveScript + '" -Stop') -WindowStyle Hidden -Wait }
            $img = [System.Drawing.Image]::FromFile($dlg.FileName)
            $bmp = New-Object System.Drawing.Bitmap($img)
            $wallBmp = Join-Path $root 'wallpaper.bmp'
            $bmp.Save($wallBmp, [System.Drawing.Imaging.ImageFormat]::Bmp)
            $bmp.Dispose(); $img.Dispose()
            Add-Type -TypeDefinition 'using System.Runtime.InteropServices; public class DihantQuickSet { [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(int a,int p,string v,int f); }' -ErrorAction SilentlyContinue
            [DihantQuickSet]::SystemParametersInfo(20, 0, $wallBmp, 3) | Out-Null
            Show-Message 'Static wallpaper updated!'
        }
    }
} $true | Out-Null

$sysInfoBox = New-Object System.Windows.Forms.TextBox
$sysInfoBox.Multiline = $true
$sysInfoBox.ReadOnly = $true
$sysInfoBox.Dock = 'Fill'
$sysInfoBox.BackColor = $bgDark
$sysInfoBox.ForeColor = [System.Drawing.Color]::WhiteSmoke
$sysInfoBox.Font = New-Object System.Drawing.Font('Consolas', 10)
$disks = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Name -in @('C','D') } | ForEach-Object {
    $freeGB = [math]::Round($_.Free / 1GB, 1)
    $usedGB = [math]::Round($_.Used / 1GB, 1)
    "Drive $($_.Name):  Free ${freeGB} GB  /  Used ${usedGB} GB"
}
$sysInfoBox.Text = @(
    '=== Dihant Cloud PC Session Info ===',
    "Computer Name : $env:COMPUTERNAME",
    "User          : $env:USERNAME",
    "OS            : Windows Server 2022 Datacenter (No Hardware GPU)",
    ($disks -join "`r`n"),
    '',
    'Live Wallpaper Log : ' + (Join-Path $stateDir 'live-wallpaper.log'),
    'App Install Logs   : ' + $stateDir,
    '',
    'REMINDER: This cloud runner is temporary. Save/upload your work before timeout!'
) -join "`r`n"
$wallTab.Controls.Add($sysInfoBox)

$wTop.BringToFront()
$sysInfoBox.BringToFront()

Refresh-InstalledState
Refresh-AppList
Build-QuickItems
Refresh-QuickList

if ($Page -eq 'Quick') { $tabs.SelectedTab = $launchTab }
elseif ($Page -eq 'Wallpaper') { $tabs.SelectedTab = $wallTab }
else { $tabs.SelectedTab = $appTab }

[void]$form.ShowDialog()