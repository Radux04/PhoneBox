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
    private readonly WebView2 _web = new() { Dock = DockStyle.Fill, DefaultBackgroundColor = Color.FromArgb(32, 32, 32) };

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
        try
        {
            var data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PhoneBox", "WebView2");
            var env = await CoreWebView2Environment.CreateAsync(null, data);
            await _web.EnsureCoreWebView2Async(env);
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
        catch
        {
            // no WebView2 runtime: the browser, as before
            Browser(_url);
            Close();
        }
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
