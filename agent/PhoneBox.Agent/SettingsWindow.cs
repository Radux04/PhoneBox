using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace PhoneBox.Agent;

/// <summary>
/// The settings in a window of their own, like the native Mac app's: the agent's settings page inside WebView2 (part of
/// Windows 11, and of Windows 10 with Edge), opened from the tray icon. One window: asking again brings it forward.
/// Without WebView2 the page opens in the browser as before. Created and used on the tray's UI thread only.
/// </summary>
public sealed class SettingsWindow : Form
{
    private static SettingsWindow? _open;
    private readonly string _url;
    private WebView2 _web = new() { Dock = DockStyle.Fill, DefaultBackgroundColor = Color.FromArgb(32, 32, 32) };

    /// <summary>Shows the window, or brings the open one forward. UI thread.</summary>
    public static void Show(string url)
    {
        if (_open is { IsDisposed: false } w)
        {
            if (w.WindowState == FormWindowState.Minimized) w.WindowState = FormWindowState.Normal;
            w.Activate();
            return;
        }
        _open = new SettingsWindow(url);
        _open.FormClosed += (_, _) => _open = null;
        _open.Show();
        _open.Activate();
    }

    private SettingsWindow(string url)
    {
        _url = url;
        Text = "PhoneBox";
        BackColor = Color.FromArgb(32, 32, 32);
        StartPosition = FormStartPosition.CenterScreen;
        MinimumSize = new Size(760, 520);
        var area = Screen.PrimaryScreen?.WorkingArea ?? new Rectangle(0, 0, 1400, 900);
        Size = new Size(Math.Min(1280, area.Width - 80), Math.Min(880, area.Height - 60));
        using (var ico = AppPaths.Resource("phonebox.ico")) if (ico is not null) Icon = new Icon(ico);
        Controls.Add(_web);
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        // the title bar in Windows' dark look, like the page under it
        var dark = 1;
        _ = DwmSetWindowAttribute(Handle, 20, ref dark, sizeof(int)); // DWMWA_USE_IMMERSIVE_DARK_MODE
        var mica = 2;
        _ = DwmSetWindowAttribute(Handle, 38, ref mica, sizeof(int)); // DWMWA_SYSTEMBACKDROP_TYPE: Mica (Windows 11)
    }

    protected override async void OnShown(EventArgs e)
    {
        base.OnShown(e);
        var data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PhoneBox", "WebView2");
        try
        {
            try
            {
                await _web.EnsureCoreWebView2Async(await CoreWebView2Environment.CreateAsync(null, data));
            }
            catch (Exception first)
            {
                // While Windows updates the WebView2 runtime, the version it names can be a folder still without its
                // msedgewebview2.exe (FileNotFound): use the newest installed version that is complete instead
                if (InstalledRuntime() is not { } folder) throw;
                Log($"WebView2 failed ({first.Message}); trying the runtime in {folder}");
                Controls.Remove(_web);
                _web.Dispose();
                _web = new WebView2 { Dock = DockStyle.Fill, DefaultBackgroundColor = Color.FromArgb(32, 32, 32) };
                Controls.Add(_web);
                await _web.EnsureCoreWebView2Async(await CoreWebView2Environment.CreateAsync(folder, data));
            }
            var core = _web.CoreWebView2;
            core.Settings.IsStatusBarEnabled = false;
            core.Settings.AreDevToolsEnabled = Debugger.IsAttached;
            core.Settings.IsZoomControlEnabled = true;
            // pages of other sites (help, GitHub, sign-ins) go to the browser; the settings stay here
            core.NewWindowRequested += (_, a) => { a.Handled = true; Browser(a.Uri); };
            core.NavigationStarting += (_, a) =>
            {
                if (!Local(a.Uri)) { a.Cancel = true; Browser(a.Uri); }
            };
            core.DocumentTitleChanged += (_, _) =>
                Text = string.IsNullOrWhiteSpace(core.DocumentTitle) || core.DocumentTitle.StartsWith("http", StringComparison.Ordinal)
                    ? "PhoneBox" : core.DocumentTitle;
            _web.Source = new Uri(_url);
        }
        catch (Exception ex)
        {
            // no WebView2 runtime: the browser, as before; the reason goes to agent.log
            Log($"WebView2 failed, opening the browser: {ex}");
            Browser(_url);
            Close();
        }
    }

    /// <summary>The newest WebView2 runtime folder (machine-wide or per user) that holds msedgewebview2.exe, or null.</summary>
    private static string? InstalledRuntime()
    {
        var roots = new[]
        {
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), "Microsoft", "EdgeWebView", "Application"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Microsoft", "EdgeWebView", "Application"),
        };
        return roots.Where(Directory.Exists).SelectMany(Directory.GetDirectories)
            .Select(d => (Dir: d, Ok: Version.TryParse(Path.GetFileName(d), out var v), V: v))
            .Where(x => x.Ok && File.Exists(Path.Combine(x.Dir, "msedgewebview2.exe")))
            .OrderByDescending(x => x.V).Select(x => x.Dir).FirstOrDefault();
    }

    /// <summary>A line in %TEMP%\phonebox-window.log: agent.log is held open by the agent's own logger.</summary>
    private static void Log(string text)
    {
        try { File.AppendAllText(Path.Combine(Path.GetTempPath(), "phonebox-window.log"), $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} {text}{Environment.NewLine}"); } catch { }
    }

    private bool Local(string uri) =>
        Uri.TryCreate(uri, UriKind.Absolute, out var u) && (u.Scheme is "about" or "data" or "blob"
            || (u.Scheme == "http" && (u.Host is "127.0.0.1" or "localhost") && u.Port == new Uri(_url).Port));

    internal static void Browser(string url)
    {
        if (!Uri.TryCreate(url, UriKind.Absolute, out var u) || u.Scheme is not ("http" or "https" or "mailto")) return;
        try { Process.Start(new ProcessStartInfo(u.AbsoluteUri) { UseShellExecute = true }); } catch { }
    }

    [DllImport("dwmapi.dll")] private static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);
}
