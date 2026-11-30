# Jöle Blok'u kaldırır (Ayarlar > Uygulamalar'dan çağrılır). Rekor ve ayarlar silinmez.
Add-Type -AssemblyName System.Windows.Forms
$title = "Jöle Blok"
$r = [Windows.Forms.MessageBox]::Show("Jöle Blok kaldırılsın mı?`n(Rekorunuz ve ayarlarınız silinmez.)", $title, "YesNo", "Question")
if ($r -ne "Yes") { exit 0 }
Get-Process JoleBlok -ErrorAction SilentlyContinue | Stop-Process -Force
foreach ($dir in @([Environment]::GetFolderPath("Desktop"), [Environment]::GetFolderPath("Programs"))) {
    Remove-Item (Join-Path $dir "Jöle Blok.lnk") -Force -ErrorAction SilentlyContinue
}
Remove-Item "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\JoleBlok" -Recurse -Force -ErrorAction SilentlyContinue
$dest = Join-Path $env:LOCALAPPDATA "Programs\Jole Blok"
Remove-Item (Join-Path $dest "JoleBlok.exe") -Force -ErrorAction SilentlyContinue
# Bu betik klasörün içinden çalıştığı için klasörü kısa bir gecikmeyle başka bir süreç siler.
Start-Process cmd.exe -ArgumentList "/c timeout /t 2 >nul & rmdir /s /q `"$dest`"" -WindowStyle Hidden
[Windows.Forms.MessageBox]::Show("Jöle Blok kaldırıldı.", $title, "OK", "Information") | Out-Null
