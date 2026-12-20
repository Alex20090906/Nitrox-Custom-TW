# Subnautica Nitrox 1.8.1.0 客製強化版 一鍵安裝腳本
# 來源: https://github.com/Alex20090906/Nitrox-Custom-TW
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo = "Alex20090906/Nitrox-Custom-TW"
$ZipName = "Nitrox_1.8.1.0_Custom_TW.zip"
$DownloadUrl = "https://github.com/$Repo/releases/latest/download/$ZipName"
$InstallDir = Join-Path $env:LOCALAPPDATA "Nitrox-Custom-TW"
$TempZip = Join-Path $env:TEMP $ZipName

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  Subnautica Nitrox 1.8.1.0 客製強化版 — 一鍵部署工具" -ForegroundColor Cyan
Write-Host "  (繁體中文 + 箱子/核電站修復 + 獨立藍圖 + 信標權限 + 時間暫停)" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. 關閉正在執行的 Nitrox
$running = Get-Process -Name "Nitrox*" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[1/5] 偵測到 Nitrox 正在執行，正在關閉..." -ForegroundColor Yellow
    $running | Stop-Process -Force
    Start-Sleep -Seconds 2
} else {
    Write-Host "[1/5] 檢查執行中程序完成" -ForegroundColor Green
}

# 2. 從 GitHub Releases 下載最新壓縮包
Write-Host "[2/5] 正在從 GitHub 下載客製強化版 (約 24 MB)..." -ForegroundColor Yellow
Write-Host "      $DownloadUrl" -ForegroundColor DarkGray
$ProgressPreference = 'SilentlyContinue'
Invoke-WebRequest -Uri $DownloadUrl -OutFile $TempZip -UseBasicParsing
$ProgressPreference = 'Continue'
$sizeMB = [math]::Round((Get-Item $TempZip).Length / 1MB, 2)
Write-Host "      下載完成 ($sizeMB MB)" -ForegroundColor Green

# 3. 解壓縮安裝至固定目錄
Write-Host "[3/5] 正在安裝至 $InstallDir ..." -ForegroundColor Yellow
if (Test-Path $InstallDir) {
    Remove-Item -Path $InstallDir -Recurse -Force
}
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Expand-Archive -Path $TempZip -DestinationPath $InstallDir -Force
Remove-Item -Path $TempZip -Force -ErrorAction SilentlyContinue
Write-Host "      安裝完成" -ForegroundColor Green

# 4. 建立桌面捷徑
Write-Host "[4/5] 正在建立桌面捷徑..." -ForegroundColor Yellow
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

# 5. 自動尋找 Subnautica 並套用安全效能優化 & 檢查 BepInEx 衝突
Write-Host "[5/5] 正在檢查 Subnautica 安裝目錄與效能設定..." -ForegroundColor Yellow
$GameDir = $null
$CandidateRoots = @("C:\Program Files (x86)\Steam", "C:\SteamLibrary", "D:\SteamLibrary", "D:\Steam", "E:\SteamLibrary", "E:\Steam", "F:\SteamLibrary")

# 從 Steam libraryfolders.vdf 自動讀取所有遊戲庫路徑
$VdfPath = "C:\Program Files (x86)\Steam\steamapps\libraryfolders.vdf"
if (Test-Path $VdfPath) {
    $vdfMatches = Select-String -Path $VdfPath -Pattern '"path"\s+"([^"]+)"'
    foreach ($m in $vdfMatches) {
        $libPath = $m.Matches[0].Groups[1].Value -replace '\\\\', '\'
        if ($libPath -and ($CandidateRoots -notcontains $libPath)) {
            $CandidateRoots += $libPath
        }
    }
}

foreach ($root in $CandidateRoots) {
    $cand = Join-Path $root "steamapps\common\Subnautica"
    if (Test-Path (Join-Path $cand "Subnautica.exe")) {
        $GameDir = $cand
        break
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
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  安裝完成！請直接雙擊桌面的「Nitrox (Subnautica 多人客製版)」" -ForegroundColor Green
Write-Host "  * 遊戲內語言選「繁體中文」即可顯示完整繁體中文" -ForegroundColor White
Write-Host "  * 遊戲中按 B 鍵可開啟「信標管理與可見權限」視窗" -ForegroundColor White
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""

$launch = Read-Host "要現在直接開啟 Nitrox 啟動器嗎？(Y/N，預設 Y)"
if ($launch -ne "N" -and $launch -ne "n") {
    Start-Process -FilePath $LauncherExe -WorkingDirectory $InstallDir
}
