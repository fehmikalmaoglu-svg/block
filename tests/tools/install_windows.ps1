# Jöle Blok'u bu bilgisayara kurar: Windows sürümünü dışa aktarır, %LOCALAPPDATA%\Programs altına
# kopyalar, Masaüstü ve Başlat menüsüne kısayol ekler. Yönetici izni gerekmez.
#   powershell -ExecutionPolicy Bypass -File tests/tools/install_windows.ps1            # dışa aktar + kur
#   powershell -ExecutionPolicy Bypass -File tests/tools/install_windows.ps1 -NoExport  # build/ içindekini kur
#   powershell -ExecutionPolicy Bypass -File tests/tools/install_windows.ps1 -Uninstall # kaldır (kayıt kalır)
param([switch]$NoExport, [switch]$Uninstall)
$ErrorActionPreference = "Stop"

$root = Resolve-Path "$PSScriptRoot\..\.."
$exe = Join-Path $root "build\windows\JoleBlok.exe"
$dest = Join-Path $env:LOCALAPPDATA "Programs\Jole Blok"
$name = "Jöle Blok.lnk"
$links = @(
    (Join-Path ([Environment]::GetFolderPath("Desktop")) $name),
    (Join-Path ([Environment]::GetFolderPath("Programs")) $name)
)

if ($Uninstall) {
    foreach ($l in $links) { if (Test-Path $l) { Remove-Item $l -Force } }
    if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
    Write-Output "Kaldırıldı. Rekor ve ayarlar %APPDATA%\Godot\app_userdata\Jöle Blok içinde duruyor."
    exit 0
}

if (-not $NoExport) {
    $godot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*\Godot_v4.7*_console.exe" |
        Select-Object -First 1
    if (-not $godot) { throw "Godot 4.7 konsol exe bulunamadı." }
    New-Item -ItemType Directory -Force (Split-Path $exe) | Out-Null
    & $godot.FullName --headless --path $root --export-release "Windows Desktop" $exe | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Dışa aktarma başarısız (çıkış $LASTEXITCODE)." }
}
if (-not (Test-Path $exe)) { throw "$exe yok; -NoExport olmadan çalıştırın." }

$running = Get-Process JoleBlok -ErrorAction SilentlyContinue
if ($running) { throw "Oyun açık; kapatıp yeniden deneyin." }

New-Item -ItemType Directory -Force $dest | Out-Null
Copy-Item $exe (Join-Path $dest "JoleBlok.exe") -Force

$shell = New-Object -ComObject WScript.Shell
foreach ($l in $links) {
    $s = $shell.CreateShortcut($l)
    $s.TargetPath = Join-Path $dest "JoleBlok.exe"
    $s.WorkingDirectory = $dest
    $s.Description = "Jöle Blok - şekerli blok bulmaca"
    $s.Save()
}
Write-Output "Kuruldu: $dest"
Write-Output "Kısayollar: Masaüstü ve Başlat menüsü ('Jöle Blok')."
