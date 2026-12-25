# Subnautica Nitrox 1.8.1.0 客製強化版 一鍵安裝腳本（含 .NET 9 自動安裝）
# 來源: https://github.com/Alex20090906/Nitrox-Custom-TW
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo = "Alex20090906/Nitrox-Custom-TW"
$ZipName = "Nitrox_1.8.1.0_Custom_TW.zip"
$DownloadUrl = "https://github.com/$Repo/releases/latest/download/$ZipName"
$InstallDir = Join-Path $env:LOCALAPPDATA "Nitrox-Custom-TW"
$TempZip = Join-Path $env:TEMP $ZipName

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  Subnautica Nitrox 1.8.1.0 客製強化版 — 一鍵安裝與部署工具" -ForegroundColor Cyan
Write-Host "  (完整多人模組 + 繁體中文 + 同步修復 + 獨立藍圖 + 信標/載具/月池鎖定)" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. 檢查並自動安裝 .NET 9.0 Runtime (x64)
function Test-DotNet9RuntimeInstalled {
    $sharedDir = Join-Path $env:ProgramFiles "dotnet\shared\Microsoft.NETCore.App"
    if (Test-Path $sharedDir) {
        $found = Get-ChildItem -Path $sharedDir -Directory -Filter "9.*" -ErrorAction SilentlyContinue
        if ($found) { return $true }
    }
    try {
        $runtimes = & dotnet --list-runtimes 2>$null
        if ($runtimes -match 'Microsoft\.NETCore\.App 9\.') { return $true }
    } catch {}
    return $false
}

Write-Host "[1/6] 正在檢查 .NET 9.0 執行環境..." -ForegroundColor Yellow
if (Test-DotNet9RuntimeInstalled) {
    Write-Host "      已安裝 .NET 9.0 Runtime" -ForegroundColor Green
} else {
    Write-Host "      尚未安裝 .NET 9.0 Runtime，正在自動安裝..." -ForegroundColor Yellow
    $installed = $false

    # 優先使用 winget 靜默安裝
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        try {
            Write-Host "      透過 winget 安裝 Microsoft.DotNet.Runtime.9..." -ForegroundColor DarkGray
            & winget install --id Microsoft.DotNet.Runtime.9 --exact --silent --accept-package-agreements --accept-source-agreements | Out-Null
            if (Test-DotNet9RuntimeInstalled) { $installed = $true }
        } catch {}
    }

    # 備援：直接從微軟官方伺服器下載最新版 .NET 9.0 Runtime (win-x64)
    if (-not $installed) {
        try {
            $ver = (Invoke-WebRequest -Uri "https://builds.dotnet.microsoft.com/dotnet/Runtime/9.0/latest.version" -UseBasicParsing).Content.Trim()
            $netUrl = "https://builds.dotnet.microsoft.com/dotnet/Runtime/$ver/dotnet-runtime-$ver-win-x64.exe"
            $netInstaller = Join-Path $env:TEMP "dotnet-runtime-$ver-win-x64.exe"
            Write-Host "      正在從微軟官方下載 .NET $ver Runtime (win-x64)..." -ForegroundColor DarkGray
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $netUrl -OutFile $netInstaller -UseBasicParsing
            $ProgressPreference = 'Continue'
            Write-Host "      正在安裝 .NET $ver Runtime（如跳出權限視窗請按「是」）..." -ForegroundColor Yellow
            $proc = Start-Process -FilePath $netInstaller -ArgumentList "/install", "/quiet", "/norestart" -Wait -PassThru
            Remove-Item -Path $netInstaller -Force -ErrorAction SilentlyContinue
            if ($proc.ExitCode -eq 0 -or $proc.ExitCode -eq 3010 -or (Test-DotNet9RuntimeInstalled)) {
                $installed = $true
            }
        } catch {
            Write-Host "      自動下載 .NET 9.0 失敗：$($_.Exception.Message)" -ForegroundColor Red
        }
    }

    if ($installed) {
        Write-Host "      .NET 9.0 Runtime 安裝完成" -ForegroundColor Green
    } else {
        Write-Host "      無法自動安裝 .NET 9.0 Runtime，請手動前往下載：" -ForegroundColor Red
        Write-Host "      https://dotnet.microsoft.com/zh-tw/download/dotnet/9.0" -ForegroundColor Yellow
    }
}

# 2. 關閉正在執行的 Nitrox
$running = Get-Process -Name "Nitrox*" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[2/6] 偵測到 Nitrox 正在執行，正在關閉..." -ForegroundColor Yellow
    $running | Stop-Process -Force
    Start-Sleep -Seconds 2
} else {
    Write-Host "[2/6] 檢查執行中程序完成" -ForegroundColor Green
}

# 3. 從 GitHub Releases 下載最新壓縮包
Write-Host "[3/6] 正在從 GitHub 下載 Nitrox 1.8.1.0 客製強化版 (約 24 MB)..." -ForegroundColor Yellow
Write-Host "      $DownloadUrl" -ForegroundColor DarkGray
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -Uri $DownloadUrl -OutFile $TempZip -UseBasicParsing
$ProgressPreference = 'Continue'
$sizeMB = [math]::Round((Get-Item $TempZip).Length / 1MB, 2)
Write-Host "      下載完成 ($sizeMB MB)" -ForegroundColor Green

# 4. 解壓縮安裝至固定目錄
Write-Host "[4/6] 正在安裝至 $InstallDir ..." -ForegroundColor Yellow
if (Test-Path $InstallDir) {
    Remove-Item -Path $InstallDir -Recurse -Force
}
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Expand-Archive -Path $TempZip -DestinationPath $InstallDir -Force
Remove-Item -Path $TempZip -Force -ErrorAction SilentlyContinue
Write-Host "      安裝完成" -ForegroundColor Green

# 5. 建立桌面捷徑
Write-Host "[5/6] 正在建立桌面捷徑..." -ForegroundColor Yellow
$LauncherExe = Join-Path $InstallDir "Nitrox.Launcher.exe"
$DesktopDir = [Environment]::GetFolderPath("Desktop")
$ShortcutPath = Join-Path $DesktopDir "Nitrox (Subnautica 多人客製版).lnk"
$Wsh = New-Object -ComObject WScript.Shell
$Sc = $Wsh.CreateShortcut($ShortcutPath)
$Sc.TargetPath = $LauncherExe
$Sc.WorkingDirectory = $InstallDir
$Sc.IconLocation = "$LauncherExe,0"
$Sc.Description = "Subnautica Nitrox 1.8.1.0 客製強化版"
$Sc.Save()
Write-Host "      已建立桌面捷徑: $ShortcutPath" -ForegroundColor Green

# 6. 自動尋找 Subnautica（支援 Steam 與 Epic Games）並套用安全效能優化與防衝突設定
Write-Host "[6/6] 正在檢查 Subnautica 安裝目錄與效能設定..." -ForegroundColor Yellow
$GameDir = $null
$CandidateRoots = @("C:\Program Files (x86)\Steam", "C:\SteamLibrary", "D:\SteamLibrary", "D:\Steam", "E:\SteamLibrary", "E:\Steam", "F:\SteamLibrary")

# 從註冊表讀取 Steam 實際安裝路徑
try {
    $regSteam = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name "SteamPath" -ErrorAction SilentlyContinue).SteamPath
    if ($regSteam) {
        $regSteamWin = $regSteam -replace '/', '\'
        if ($CandidateRoots -notcontains $regSteamWin) {
            $CandidateRoots = @($regSteamWin) + $CandidateRoots
        }
    }
} catch {}

# 從所有可能的 Steam libraryfolders.vdf 自動讀取遊戲庫路徑
$VdfCandidates = @()
foreach ($r in $CandidateRoots) {
    $v = [System.IO.Path]::Combine($r, "steamapps\libraryfolders.vdf")
    if ((Test-Path -LiteralPath $v -ErrorAction SilentlyContinue) -and ($VdfCandidates -notcontains $v)) {
        $VdfCandidates += $v
    }
}
foreach ($vdf in $VdfCandidates) {
    $vdfMatches = Select-String -LiteralPath $vdf -Pattern '"path"\s+"([^"]+)"' -ErrorAction SilentlyContinue
    foreach ($m in $vdfMatches) {
        $libPath = $m.Matches[0].Groups[1].Value -replace '\\\\', '\'
        if ($libPath -and ($CandidateRoots -notcontains $libPath)) {
            $CandidateRoots += $libPath
        }
    }
}

foreach ($root in $CandidateRoots) {
    $cand = [System.IO.Path]::Combine($root, "steamapps\common\Subnautica")
    if (Test-Path -LiteralPath ([System.IO.Path]::Combine($cand, "Subnautica.exe")) -ErrorAction SilentlyContinue) {
        $GameDir = $cand
        break
    }
}

# 也檢查常見 Epic Games 路徑
if (-not $GameDir) {
    foreach ($epic in @("C:\Program Files\Epic Games\Subnautica", "D:\Epic Games\Subnautica", "E:\Epic Games\Subnautica")) {
        if (Test-Path -LiteralPath ([System.IO.Path]::Combine($epic, "Subnautica.exe")) -ErrorAction SilentlyContinue) {
            $GameDir = $epic
            break
        }
    }
}

if ($GameDir) {
    Write-Host "      找到 Subnautica: $GameDir" -ForegroundColor Green

    # 設定 Nitrox 偏好遊戲路徑
    if (-not (Test-Path "HKCU:\Software\Nitrox")) {
        New-Item -Path "HKCU:\Software\Nitrox" -Force | Out-Null
    }
    Set-ItemProperty -Path "HKCU:\Software\Nitrox" -Name "PreferredGamePath" -Value $GameDir

    # 優化 boot.config
    $BootCfg = Join-Path $GameDir "Subnautica_Data\boot.config"
    if (Test-Path $BootCfg) {
        if (-not (Test-Path "$BootCfg.bak")) { Copy-Item $BootCfg "$BootCfg.bak" }
        $lines = Get-Content $BootCfg
        $wanted = @{
            'gfx-enable-gfx-jobs' = '1'
            'gfx-enable-native-gfx-jobs' = '1'
            'gc-max-time-slice' = '3'
        }
        foreach ($k in $wanted.Keys) {
            if ($lines -match "^$k=") { $lines = $lines -replace "^$k=.*", "$k=$($wanted[$k])" }
            else { $lines += "$k=$($wanted[$k])" }
        }
        Set-Content -Path $BootCfg -Value $lines -Encoding ASCII
        Write-Host "      已套用多執行緒渲染與 GC 優化 (boot.config)" -ForegroundColor Green
    }

    # 檢查並停用衝突的 BepInEx doorstop
    $Doorstop = Join-Path $GameDir "doorstop_config.ini"
    if (Test-Path $Doorstop) {
        $dsText = Get-Content $Doorstop -Raw
        if ($dsText -match '(?m)^enabled\s*=\s*true') {
            $dsText = $dsText -replace '(?m)^enabled\s*=\s*true', 'enabled = false'
            Set-Content -Path $Doorstop -Value $dsText -Encoding ASCII -NoNewline
            Write-Host "      偵測到 BepInEx，已自動暫時關閉以避免卡在警告畫面 (不刪除模組)" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "      未自動偵測到 Subnautica，首次開啟 Nitrox 時手動選擇遊戲資料夾即可。" -ForegroundColor DarkYellow
}

Write-Host ""
Write-Host "======================================================================" -ForegroundColor Green
Write-Host "  安裝完成！請直接雙擊桌面的「Nitrox (Subnautica 多人客製版)」" -ForegroundColor Green
Write-Host "  * 遊戲內語言選「繁體中文」即可顯示完整繁體中文" -ForegroundColor White
Write-Host "  * 按 [B] 鍵：開啟「信標、時間暫停、載具/月池權限、獨眼巨人改裝」" -ForegroundColor White
Write-Host "  * 按 [L] 鍵：準星對準載具/獨眼巨人/月池/箱子一鍵上鎖或解鎖" -ForegroundColor White
Write-Host "  * 按 [G] 鍵：在獨眼巨人內一秒切換雙停泊艙（海蛾號 ⇄ 海蝦號）" -ForegroundColor White
Write-Host "  * 按 [U] 鍵：在海蝦號/海蛾號駕駛艙內直接更換升級模組與手臂" -ForegroundColor White
Write-Host "======================================================================" -ForegroundColor Green
Write-Host ""

$launch = Read-Host "要現在直接開啟 Nitrox 啟動器嗎？(Y/N，預設 Y)"
if ($launch -ne "N" -and $launch -ne "n") {
    Start-Process -FilePath $LauncherExe -WorkingDirectory $InstallDir
}
