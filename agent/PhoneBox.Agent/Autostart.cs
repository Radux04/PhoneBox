namespace PhoneBox.Agent;

/// <summary>
/// Start with Windows: a shortcut to this exe in the user's Startup folder. One place for the tray menu's item and the
/// settings page's switch, so both always show the same state. Nothing elsewhere (macOS and Linux have their own ways).
/// </summary>
public static class Autostart
{
    public static bool Supported => OperatingSystem.IsWindows();

    public static bool On => Supported && File.Exists(AppPaths.StartupShortcut);

    /// <summary>Adds or removes the shortcut; null when done, else the reason.</summary>
    public static string? Set(bool on)
    {
        if (!Supported) return "Start with Windows is only on Windows";
        try
        {
            if (!on)
            {
                if (File.Exists(AppPaths.StartupShortcut)) File.Delete(AppPaths.StartupShortcut);
                return null;
            }
            var shellType = Type.GetTypeFromProgID("WScript.Shell") ?? throw new InvalidOperationException("WScript.Shell is missing");
            dynamic shell = Activator.CreateInstance(shellType)!;
            dynamic lnk = shell.CreateShortcut(AppPaths.StartupShortcut);
            lnk.TargetPath = Environment.ProcessPath;
            lnk.WorkingDirectory = Path.GetDirectoryName(Environment.ProcessPath);
            lnk.Description = "PhoneBox agent";
            lnk.Save();
            return null;
        }
        catch (Exception ex) { return ex.Message; }
    }
}
