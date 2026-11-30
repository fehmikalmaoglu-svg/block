# build/windows/JoleBlok.exe'den tek dosyalık kurulum programı üretir: build/JoleBlok-Kurulum.exe
# Windows'taki .NET Framework derleyicisini (csc) kullanır, ek program gerekmez.
#   powershell -ExecutionPolicy Bypass -File tests/tools/installer/build_installer.ps1            # dışa aktar + paketle
#   powershell -ExecutionPolicy Bypass -File tests/tools/installer/build_installer.ps1 -NoExport  # build/ içindekini paketle
param([switch]$NoExport)
$ErrorActionPreference = "Stop"
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$game = Join-Path $root "build\windows\JoleBlok.exe"
$out = Join-Path $root "build\JoleBlok-Kurulum.exe"
$work = Join-Path $root "build\installer"

if (-not $NoExport) {
    $godot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*\Godot_v4.7*_console.exe" |
        Select-Object -First 1
    if (-not $godot) { throw "Godot 4.7 konsol exe bulunamadı." }
    New-Item -ItemType Directory -Force (Split-Path $game) | Out-Null
    & $godot.FullName --headless --path $root --export-release "Windows Desktop" $game | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Dışa aktarma başarısız (çıkış $LASTEXITCODE)." }
}
if (-not (Test-Path $game)) { throw "$game yok; -NoExport olmadan çalıştırın." }

if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory $work | Out-Null

# Oyunu sıkıştır.
$gzPath = Join-Path $work "JoleBlok.exe.gz"
$in = [IO.File]::OpenRead($game)
$outStream = [IO.File]::Create($gzPath)
$gz = New-Object IO.Compression.GZipStream($outStream, [IO.Compression.CompressionLevel]::Optimal)
$in.CopyTo($gz)
$gz.Dispose(); $outStream.Dispose(); $in.Dispose()

# Kaldırma betiği BOM'lu UTF-8 olsun ki PowerShell 5.1 Türkçe karakterleri doğru okusun.
$ps = Join-Path $work "kaldir.ps1"
[IO.File]::WriteAllText($ps, [IO.File]::ReadAllText("$PSScriptRoot\kaldir.ps1", [Text.Encoding]::UTF8), (New-Object Text.UTF8Encoding $true))

$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /optimize+ /codepage:65001 "/out:$out" "/win32icon:$root\icon.ico" `
    "/resource:$gzPath,JoleBlok.exe.gz" "/resource:$ps,kaldir.ps1" `
    /r:System.Windows.Forms.dll "$PSScriptRoot\Kurulum.cs"
if ($LASTEXITCODE -ne 0) { throw "Derleme başarısız." }
Remove-Item $work -Recurse -Force
Write-Output ("Hazır: {0} ({1:N1} MB)" -f $out, ((Get-Item $out).Length / 1MB))
