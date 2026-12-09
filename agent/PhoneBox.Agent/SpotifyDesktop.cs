#if WINDOWS
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using Accessibility;

namespace PhoneBox.Agent;

/// <summary>
/// The shuffle button of Spotify's desktop app, pressed through Windows accessibility (MSAA, which WinForms already brings).
/// Spotify's Web API has no Smart Shuffle switch; the app's button cycles shuffle, Smart Shuffle, off. Spotify shows its
/// buttons to accessibility only when it was started with --force-renderer-accessibility (otherwise only its title bar is
/// there, and this returns false).
/// </summary>
internal static class SpotifyDesktop
{
    // shortcut: finds the button by its label in English and Italian; add other Spotify languages' word for shuffle when needed
    private static readonly Regex ShuffleLabel = new("shuffle|casuale", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
    private const uint ObjIdClient = 0xFFFFFFFC; // OBJID_CLIENT
    private const int RolePushButton = 0x2B, Self = 0;

    [DllImport("oleacc.dll")]
    private static extern int AccessibleObjectFromWindow(IntPtr hwnd, uint id, ref Guid iid, [MarshalAs(UnmanagedType.Interface)] out IAccessible? acc);
    [DllImport("oleacc.dll")]
    private static extern int AccessibleChildren(IAccessible parent, int start, int count, [Out] object[] children, out int obtained);

    private static readonly Lock Gate = new();
    private static IAccessible? _button; // found last time: walking Spotify's tree takes about two seconds, the button stays

    /// <summary>Presses the app's shuffle button once. False when Spotify isn't open or doesn't show its buttons.</summary>
    public static bool PressShuffle()
    {
        lock (Gate)
        {
            // the one found before, while it is still a shuffle button (a restarted Spotify makes it fail: then search again)
            try { if (_button is { } known && IsShuffle(known)) { known.accDoDefaultAction(Self); return true; } }
            catch (COMException) { }
            _button = Search();
            if (_button is null) return false;
            _button.accDoDefaultAction(Self);
            return true;
        }
    }

    private static IAccessible? Search()
    {
        foreach (var process in Process.GetProcessesByName("Spotify"))
        {
            using (process)
            {
                if (process.MainWindowHandle == 0) continue;
                var iid = typeof(IAccessible).GUID;
                if (AccessibleObjectFromWindow(process.MainWindowHandle, ObjIdClient, ref iid, out var root) != 0 || root is null) continue;
                if (Find(root, 0) is { } shuffle) return shuffle;
            }
        }
        return null;
    }

    /// <summary>
    /// The last shuffle button in the tree: the player bar comes after a playlist page's own shuffle button. Walked from the
    /// end (descendants before their parent), so the search stops at the player bar instead of crossing the whole window.
    /// </summary>
    private static IAccessible? Find(IAccessible node, int depth)
    {
        int count;
        try { count = node.accChildCount; } catch (COMException) { return null; }
        if (count <= 0 || depth > 60) return null;
        var children = new object[count];
        if (AccessibleChildren(node, 0, count, children, out var obtained) != 0) return null;
        for (var i = obtained - 1; i >= 0; i--)
        {
            if (children[i] is not IAccessible child) continue; // plain child ids are leaves without buttons
            if (Find(child, depth + 1) is { } deeper) return deeper;
            if (IsShuffle(child)) return child;
        }
        return null;
    }

    private static bool IsShuffle(IAccessible element)
    {
        try { return element.get_accRole(Self) is int role && role == RolePushButton && ShuffleLabel.IsMatch(element.get_accName(Self) ?? ""); }
        catch (COMException) { return false; }
    }
}
#endif
