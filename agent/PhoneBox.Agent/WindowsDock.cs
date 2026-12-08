using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
#if WINDOWS
using System.Drawing;
using System.Drawing.Imaging;
#endif

namespace PhoneBox.Agent;

/// <summary>
/// The Dock widget on Windows: the apps that have a window in Alt+Tab, oldest first, like the native Mac app's Dock.
/// An app is its program file (id = the file name without ".exe", lower case). A tap brings its front window forward,
/// restored when minimised. Icons are the program's own, 256 px. Elsewhere (Linux, the .NET agent on macOS) it is empty.
/// </summary>
public static class WindowsDock
{
    public sealed record App(string Id, string Name, bool Active, bool Hidden);

#if WINDOWS
    private sealed record Entry(string Id, string Name, string? Path, DateTime Started, List<IntPtr> Windows);

    private static readonly object Gate = new();
    private static (DateTime At, List<Entry> List)? _cached;
    private static readonly Dictionary<string, byte[]> Icons = [];
    private static readonly Dictionary<string, string> Names = []; // exe path -> its description, read once

    public static IReadOnlyList<App> List()
    {
        var entries = Read(fresh: false);
        var fg = GetForegroundWindow();
        return entries.Select(e => new App(e.Id, e.Name, e.Windows.Contains(fg) || e.Windows.Any(w => Root(fg) == w),
            e.Windows.All(IsIconic))).ToList();
    }

    public static byte[]? Icon(string id)
    {
        lock (Gate) if (Icons.TryGetValue(id, out var hit)) return hit;
        var path = Read(fresh: false).FirstOrDefault(e => e.Id == id)?.Path;
        if (path is null) return null;
        var png = ShellIcon(path, 256);
        if (png is not null) lock (Gate) { if (Icons.Count > 200) Icons.Clear(); Icons[id] = png; }
        return png;
    }

    /// <summary>Brings the app forward (by id), or the one whose name or file matches <paramref name="appName"/> (the
    /// Now playing widget's player, e.g. "Spotify"). False when no such app has a window.</summary>
    public static bool Show(string? id, string? appName = null)
    {
        var entries = Read(fresh: true);
        var e = id is { Length: > 0 } ? entries.FirstOrDefault(x => x.Id == id)
            : appName is { Length: > 0 } ? entries.FirstOrDefault(x => Matches(x, appName)) : null;
        if (e is null || e.Windows.Count == 0) return false;
        var hwnd = e.Windows[0]; // EnumWindows goes front to back: the app's most recent window
        if (IsIconic(hwnd)) ShowWindow(hwnd, SW_RESTORE);
        // Windows lets only the foreground app hand the focus on; a key event makes this process count as having had input
        keybd_event(VK_MENU, 0, 0, 0);
        keybd_event(VK_MENU, 0, KEYEVENTF_KEYUP, 0);
        var ok = SetForegroundWindow(hwnd);
        if (!ok)
        {
            // second try: borrow the foreground thread's input queue for a moment
            var fgThread = GetWindowThreadProcessId(GetForegroundWindow(), out _);
            var me = GetCurrentThreadId();
            if (fgThread != 0 && fgThread != me && AttachThreadInput(me, fgThread, true))
            {
                try { BringWindowToTop(hwnd); ok = SetForegroundWindow(hwnd); }
                finally { AttachThreadInput(me, fgThread, false); }
            }
        }
        lock (Gate) _cached = null;
        return ok || GetForegroundWindow() == hwnd;
    }

    private static bool Matches(Entry e, string appName)
    {
        var want = appName.Trim();
        if (want.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)) want = want[..^4];
        return e.Id.Equals(want, StringComparison.OrdinalIgnoreCase)
            || e.Name.Equals(want, StringComparison.OrdinalIgnoreCase)
            || e.Name.Contains(want, StringComparison.OrdinalIgnoreCase)
            || want.Contains(e.Id, StringComparison.OrdinalIgnoreCase) && e.Id.Length >= 4;
    }

    private static List<Entry> Read(bool fresh)
    {
        lock (Gate)
        {
            // the widget asks every 2 s; a list a second old is good enough and spares a walk over every window
            if (!fresh && _cached is { } c && DateTime.UtcNow - c.At < TimeSpan.FromSeconds(1)) return c.List;
        }
        var byId = new Dictionary<string, Entry>();
        var order = new List<Entry>();
        var own = Environment.ProcessId;
        EnumWindows((hwnd, _) =>
        {
            try
            {
                if (!InAltTab(hwnd)) return true;
                GetWindowThreadProcessId(hwnd, out var pid);
                if (pid == own) return true;
                // a Store app's frame belongs to ApplicationFrameHost; the app itself owns the CoreWindow inside it
                if (ProcessPath((int)pid) is { } framePath && System.IO.Path.GetFileName(framePath).Equals("ApplicationFrameHost.exe", StringComparison.OrdinalIgnoreCase))
                {
                    var inner = 0u;
                    EnumChildWindows(hwnd, (child, _) =>
                    {
                        GetWindowThreadProcessId(child, out var cp);
                        if (cp != pid) { inner = cp; return false; }
                        return true;
                    }, IntPtr.Zero);
                    if (inner == 0) return true; // suspended: nothing to bring forward but a frame
                    pid = inner;
                }
                var path = ProcessPath((int)pid);
                var id = path is null ? "pid" + pid : System.IO.Path.GetFileNameWithoutExtension(path).ToLowerInvariant();
                if (!byId.TryGetValue(id, out var entry))
                {
                    var started = DateTime.MaxValue;
                    try { using var p = Process.GetProcessById((int)pid); started = p.StartTime; } catch { }
                    entry = new Entry(id, DisplayName(path, hwnd), path, started, []);
                    byId[id] = entry;
                    order.Add(entry);
                }
                entry.Windows.Add(hwnd);
            }
            catch { }
            return true;
        }, IntPtr.Zero);
        var list = order.OrderBy(e => e.Started).ToList();
        lock (Gate) _cached = (DateTime.UtcNow, list);
        return list;
    }

    /// <summary>What Alt+Tab set to "all desktops" shows: visible, unowned (or marked as an app window), not a tool window,
    /// titled, and not cloaked, except by the shell for being on another virtual desktop.</summary>
    private static bool InAltTab(IntPtr hwnd)
    {
        if (!IsWindowVisible(hwnd) || GetWindowTextLength(hwnd) == 0) return false;
        var ex = (long)GetWindowLongPtr(hwnd, GWL_EXSTYLE);
        if ((ex & WS_EX_TOOLWINDOW) != 0) return false;
        if (GetWindow(hwnd, GW_OWNER) != IntPtr.Zero && (ex & WS_EX_APPWINDOW) == 0) return false;
        if ((ex & WS_EX_NOACTIVATE) != 0 && (ex & WS_EX_APPWINDOW) == 0) return false;
        if (DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, out var cloaked, sizeof(int)) == 0 && cloaked != 0
            && !(cloaked == DWM_CLOAKED_SHELL && OnOtherDesktop(hwnd))) return false;
        var cls = new StringBuilder(64);
        GetClassName(hwnd, cls, cls.Capacity);
        return cls.ToString() is not ("Progman" or "WorkerW" or "Shell_TrayWnd" or "Shell_SecondaryTrayWnd");
    }

    /// <summary>
    /// The shell cloaks the windows of the other virtual desktops, and also windows that are not shown anywhere (a closed
    /// Store app's frame, for one). Only the first have a desktop: Windows names it, and it is not the current one.
    /// </summary>
    private static bool OnOtherDesktop(IntPtr hwnd)
    {
        try
        {
            var vdm = Desktops.Value;
            if (vdm is null) return false;
            if (vdm.GetWindowDesktopId(hwnd, out var desktop) != 0 || desktop == Guid.Empty) return false;
            return vdm.IsWindowOnCurrentVirtualDesktop(hwnd, out var here) == 0 && !here;
        }
        catch { return false; }
    }

    private static readonly Lazy<IVirtualDesktopManager?> Desktops = new(() =>
    {
        try
        {
            return Type.GetTypeFromCLSID(new Guid("aa509086-5ca9-4c25-8f95-589d3c07b48a")) is { } t
                ? Activator.CreateInstance(t) as IVirtualDesktopManager : null;
        }
        catch { return null; }
    });

    /// <summary>Windows' public virtual desktop interface (shobjidl_core.h).</summary>
    [ComImport, Guid("a5cd92ff-29be-454c-8d04-d82879fb3f1b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IVirtualDesktopManager
    {
        [PreserveSig] int IsWindowOnCurrentVirtualDesktop(IntPtr topLevelWindow, [MarshalAs(UnmanagedType.Bool)] out bool onCurrentDesktop);
        [PreserveSig] int GetWindowDesktopId(IntPtr topLevelWindow, out Guid desktopId);
        [PreserveSig] int MoveWindowToDesktop(IntPtr topLevelWindow, ref Guid desktopId);
    }

    private static IntPtr Root(IntPtr hwnd) => hwnd == IntPtr.Zero ? hwnd : GetAncestor(hwnd, GA_ROOTOWNER);

    private static string DisplayName(string? path, IntPtr hwnd)
    {
        if (path is null)
        {
            var sb = new StringBuilder(256);
            GetWindowText(hwnd, sb, sb.Capacity);
            return sb.ToString();
        }
        lock (Gate) if (Names.TryGetValue(path, out var known)) return known;
        string name;
        try
        {
            var info = FileVersionInfo.GetVersionInfo(path);
            name = !string.IsNullOrWhiteSpace(info.FileDescription) ? info.FileDescription.Trim()
                : !string.IsNullOrWhiteSpace(info.ProductName) ? info.ProductName.Trim()
                : System.IO.Path.GetFileNameWithoutExtension(path);
        }
        catch { name = System.IO.Path.GetFileNameWithoutExtension(path); }
        lock (Gate) Names[path] = name;
        return name;
    }

    private static string? ProcessPath(int pid)
    {
        var h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid);
        if (h == IntPtr.Zero) return null;
        try
        {
            var sb = new StringBuilder(1024);
            var size = sb.Capacity;
            return QueryFullProcessImageName(h, 0, sb, ref size) ? sb.ToString() : null;
        }
        finally { CloseHandle(h); }
    }

    /// <summary>The file's icon as the shell draws it, at <paramref name="size"/> px with its transparency, as PNG.</summary>
    private static byte[]? ShellIcon(string path, int size)
    {
        IntPtr hbm = IntPtr.Zero;
        try
        {
            var iid = typeof(IShellItemImageFactory).GUID;
            SHCreateItemFromParsingName(path, IntPtr.Zero, ref iid, out var factory);
            try
            {
                if (factory.GetImage(new SIZE { cx = size, cy = size }, SIIGBF_ICONONLY | SIIGBF_BIGGERSIZEOK, out hbm) != 0 || hbm == IntPtr.Zero) return Fallback(path);
            }
            finally { Marshal.ReleaseComObject(factory); }
            using var bmp = Image.FromHbitmap(hbm);
            var rect = new Rectangle(0, 0, bmp.Width, bmp.Height);
            var data = bmp.LockBits(rect, ImageLockMode.ReadOnly, bmp.PixelFormat);
            try
            {
                // FromHbitmap drops the alpha channel's meaning, not its bytes: read them back as ARGB
                using var argb = new Bitmap(data.Width, data.Height, data.Stride, PixelFormat.Format32bppArgb, data.Scan0);
                using var ms = new MemoryStream();
                argb.Save(ms, ImageFormat.Png);
                return ms.ToArray();
            }
            finally { bmp.UnlockBits(data); }
        }
        catch { return Fallback(path); }
        finally { if (hbm != IntPtr.Zero) DeleteObject(hbm); }
    }

    private static byte[]? Fallback(string path)
    {
        try
        {
            using var ico = System.Drawing.Icon.ExtractAssociatedIcon(path);
            if (ico is null) return null;
            using var bmp = ico.ToBitmap();
            using var ms = new MemoryStream();
            bmp.Save(ms, ImageFormat.Png);
            return ms.ToArray();
        }
        catch { return null; }
    }

    // ---------------------------------------------------------------- Win32
    private delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
    private const int GWL_EXSTYLE = -20, GW_OWNER = 4, GA_ROOTOWNER = 3, SW_RESTORE = 9, DWMWA_CLOAKED = 14, DWM_CLOAKED_SHELL = 2;
    private const long WS_EX_TOOLWINDOW = 0x80, WS_EX_APPWINDOW = 0x40000, WS_EX_NOACTIVATE = 0x08000000;
    private const byte VK_MENU = 0x12;
    private const uint KEYEVENTF_KEYUP = 2, PROCESS_QUERY_LIMITED_INFORMATION = 0x1000;
    private const int SIIGBF_BIGGERSIZEOK = 0x1, SIIGBF_ICONONLY = 0x4;

    [StructLayout(LayoutKind.Sequential)] private struct SIZE { public int cx, cy; }

    [ComImport, Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IShellItemImageFactory { [PreserveSig] int GetImage(SIZE size, int flags, out IntPtr phbm); }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    private static extern void SHCreateItemFromParsingName(string path, IntPtr pbc, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out IShellItemImageFactory ppv);
    [DllImport("gdi32.dll")] private static extern bool DeleteObject(IntPtr h);
    [DllImport("user32.dll")] private static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] private static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr lParam);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] private static extern bool IsIconic(IntPtr hwnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetWindowTextLength(IntPtr hwnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetWindowText(IntPtr hwnd, StringBuilder sb, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr hwnd, StringBuilder sb, int max);
    [DllImport("user32.dll")] private static extern IntPtr GetWindowLongPtr(IntPtr hwnd, int index);
    [DllImport("user32.dll")] private static extern IntPtr GetWindow(IntPtr hwnd, int cmd);
    [DllImport("user32.dll")] private static extern IntPtr GetAncestor(IntPtr hwnd, int flags);
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll")] private static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] private static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] private static extern bool BringWindowToTop(IntPtr hwnd);
    [DllImport("user32.dll")] private static extern bool ShowWindow(IntPtr hwnd, int cmd);
    [DllImport("user32.dll")] private static extern bool AttachThreadInput(uint from, uint to, bool attach);
    [DllImport("user32.dll")] private static extern void keybd_event(byte vk, byte scan, uint flags, nuint extra);
    [DllImport("kernel32.dll")] private static extern uint GetCurrentThreadId();
    [DllImport("kernel32.dll")] private static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll")] private static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] private static extern bool QueryFullProcessImageName(IntPtr h, int flags, StringBuilder sb, ref int size);
    [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out int value, int size);
#else
    public static IReadOnlyList<App> List() => [];
    public static byte[]? Icon(string id) => null;
    public static bool Show(string? id, string? appName = null) => false;
#endif
}
