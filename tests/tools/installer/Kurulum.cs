// Jöle Blok kurulum programı. build_installer.ps1 bunu .NET Framework csc ile derler;
// oyun (JoleBlok.exe.gz) ve kaldırma betiği (kaldir.ps1) içine kaynak olarak gömülür.
// Kurulum yönetici izni istemez: %LOCALAPPDATA%\Programs\Jole Blok, Masaüstü + Başlat kısayolu,
// Ayarlar > Uygulamalar'da kaldırma kaydı.
using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Jöle Blok Kurulumu")]
[assembly: AssemblyProduct("Jöle Blok")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class Kurulum
{
    const string Title = "Jöle Blok Kurulumu";
    const string Name = "Jöle Blok";
    const string Version = "1.0.0";
    const string RegKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\JoleBlok";

    [STAThread]
    static int Main(string[] args)
    {
        Application.EnableVisualStyles();
        bool quiet = Array.Exists(args, a => a.Equals("/sessiz", StringComparison.OrdinalIgnoreCase));
        string dest = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Programs\Jole Blok");
        string exe = Path.Combine(dest, "JoleBlok.exe");
        try
        {
            if (!quiet && Ask("Jöle Blok " + Version + " bu bilgisayara kurulsun mu?\n\nKonum: " + dest, MessageBoxIcon.Question) != DialogResult.Yes)
                return 1;
            while (Process.GetProcessesByName("JoleBlok").Length > 0)
            {
                if (quiet) return 2;
                if (MessageBox.Show("Oyun açık. Kapatıp Tamam'a basın.", Title, MessageBoxButtons.OKCancel, MessageBoxIcon.Warning) != DialogResult.OK)
                    return 1;
            }
            Directory.CreateDirectory(dest);
            Assembly me = Assembly.GetExecutingAssembly();
            using (Stream src = me.GetManifestResourceStream("JoleBlok.exe.gz"))
            using (GZipStream gz = new GZipStream(src, CompressionMode.Decompress))
            using (FileStream f = File.Create(exe))
                gz.CopyTo(f);
            using (Stream src = me.GetManifestResourceStream("kaldir.ps1"))
            using (FileStream f = File.Create(Path.Combine(dest, "kaldir.ps1")))
                src.CopyTo(f);

            foreach (Environment.SpecialFolder sf in new[] { Environment.SpecialFolder.DesktopDirectory, Environment.SpecialFolder.Programs })
                Shortcut(Path.Combine(Environment.GetFolderPath(sf), Name + ".lnk"), exe, dest);

            using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RegKey))
            {
                k.SetValue("DisplayName", Name);
                k.SetValue("DisplayIcon", exe);
                k.SetValue("DisplayVersion", Version);
                k.SetValue("Publisher", "fehmi");
                k.SetValue("InstallLocation", dest);
                k.SetValue("UninstallString", "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + Path.Combine(dest, "kaldir.ps1") + "\"");
                k.SetValue("NoModify", 1, RegistryValueKind.DWord);
                k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                k.SetValue("EstimatedSize", (int)(new FileInfo(exe).Length / 1024), RegistryValueKind.DWord);
            }

            if (!quiet && Ask("Jöle Blok kuruldu. Masaüstünde ve Başlat menüsünde kısayolu var.\n\nŞimdi oynamak ister misiniz?", MessageBoxIcon.Information) == DialogResult.Yes)
                Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = dest });
            return 0;
        }
        catch (Exception e)
        {
            if (!quiet) MessageBox.Show("Kurulum başarısız:\n" + e.Message, Title, MessageBoxButtons.OK, MessageBoxIcon.Error);
            else Console.Error.WriteLine(e);
            return 3;
        }
    }

    static DialogResult Ask(string text, MessageBoxIcon icon)
    {
        return MessageBox.Show(text, Title, MessageBoxButtons.YesNo, icon);
    }

    static void Shortcut(string path, string target, string workDir)
    {
        Type t = Type.GetTypeFromProgID("WScript.Shell");
        object shell = Activator.CreateInstance(t);
        object lnk = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { path });
        Type lt = lnk.GetType();
        lt.InvokeMember("TargetPath", BindingFlags.SetProperty, null, lnk, new object[] { target });
        lt.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, lnk, new object[] { workDir });
        lt.InvokeMember("Description", BindingFlags.SetProperty, null, lnk, new object[] { "Jöle Blok - şekerli blok bulmaca" });
        lt.InvokeMember("Save", BindingFlags.InvokeMethod, null, lnk, null);
    }
}
