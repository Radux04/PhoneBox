using System.Runtime.InteropServices;

namespace PhoneBox.Agent;

/// <summary>
/// Knows when this PC's screen is off, like the native Mac app's ScreenWatch: the session is locked, the PC is going to
/// sleep, the display is off or the screen saver runs. With Settings › Display › Follow the PC's screen on, the state
/// carries "screenOff" and the panels (Android, iPhone, iPad) turn black and let their device sleep until it is back.
/// </summary>
public static class WindowsScreenWatch
{
    /// <summary>Null on other systems, or before the watcher has started.</summary>
    public static bool? Off
    {
        get
        {
#if WINDOWS
            if (!_started) return null;
            return _locked || _suspending || _displayOff || ScreenSaverRunning();
#else
            return null;
#endif
        }
    }

#if WINDOWS
    private static volatile bool _started, _locked, _suspending, _displayOff;
    private static readonly object StartGate = new();

    /// <summary>Starts the hidden window that receives the session and power messages, once.</summary>
    public static void Start()
    {
        lock (StartGate)
        {
            if (_started) return;
            _started = true;
        }
        var t = new Thread(() =>
        {
            try
            {
                using var w = new Receiver();
                System.Windows.Forms.Application.Run();
            }
            catch { _started = false; }
        }) { IsBackground = true, Name = "screen watch" };
        t.SetApartmentState(ApartmentState.STA);
        t.Start();
    }

    private static bool ScreenSaverRunning()
    {
        var running = 0;
        return SystemParametersInfo(SPI_GETSCREENSAVERRUNNING, 0, ref running, 0) && running != 0;
    }

    private sealed class Receiver : System.Windows.Forms.NativeWindow, IDisposable
    {
        private readonly IntPtr _power;

        public Receiver()
        {
            CreateHandle(new System.Windows.Forms.CreateParams { Caption = "PhoneBox screen watch" });
            WTSRegisterSessionNotification(Handle, NOTIFY_FOR_THIS_SESSION);
            var guid = GUID_CONSOLE_DISPLAY_STATE;
            _power = RegisterPowerSettingNotification(Handle, ref guid, DEVICE_NOTIFY_WINDOW_HANDLE);
        }

        protected override void WndProc(ref System.Windows.Forms.Message m)
        {
            switch (m.Msg)
            {
                case WM_WTSSESSION_CHANGE:
                    var code = m.WParam.ToInt32();
                    if (code is WTS_SESSION_LOCK or WTS_CONSOLE_DISCONNECT) _locked = true;
                    else if (code is WTS_SESSION_UNLOCK or WTS_CONSOLE_CONNECT) _locked = false;
                    break;
                case WM_POWERBROADCAST:
                    var ev = m.WParam.ToInt32();
                    if (ev == PBT_APMSUSPEND)
                    {
                        _suspending = true;
                        // the stream sends once a second: give it the time to tell the panels before Windows sleeps
                        Thread.Sleep(1300);
                    }
                    else if (ev is PBT_APMRESUMEAUTOMATIC or PBT_APMRESUMESUSPEND) _suspending = false;
                    else if (ev == PBT_POWERSETTINGCHANGE && m.LParam != IntPtr.Zero)
                    {
                        var setting = Marshal.PtrToStructure<POWERBROADCAST_SETTING>(m.LParam);
                        if (setting.PowerSetting == GUID_CONSOLE_DISPLAY_STATE)
                            _displayOff = Marshal.ReadInt32(m.LParam, 20) == 0; // 0 off, 1 on, 2 dimmed
                    }
                    m.Result = (IntPtr)1;
                    return;
            }
            base.WndProc(ref m);
        }

        public void Dispose()
        {
            if (_power != IntPtr.Zero) UnregisterPowerSettingNotification(_power);
            if (Handle != IntPtr.Zero) { WTSUnRegisterSessionNotification(Handle); DestroyHandle(); }
        }
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct POWERBROADCAST_SETTING { public Guid PowerSetting; public uint DataLength; }

    private static readonly Guid GUID_CONSOLE_DISPLAY_STATE = new("6fe69556-704a-47a0-8f24-c28d936fda47");
    private const int WM_WTSSESSION_CHANGE = 0x02B1, WM_POWERBROADCAST = 0x0218;
    private const int WTS_CONSOLE_CONNECT = 1, WTS_CONSOLE_DISCONNECT = 2, WTS_SESSION_LOCK = 7, WTS_SESSION_UNLOCK = 8;
    private const int PBT_APMSUSPEND = 4, PBT_APMRESUMESUSPEND = 7, PBT_APMRESUMEAUTOMATIC = 0x12, PBT_POWERSETTINGCHANGE = 0x8013;
    private const int NOTIFY_FOR_THIS_SESSION = 0, DEVICE_NOTIFY_WINDOW_HANDLE = 0, SPI_GETSCREENSAVERRUNNING = 0x72;

    [DllImport("wtsapi32.dll")] private static extern bool WTSRegisterSessionNotification(IntPtr hwnd, int flags);
    [DllImport("wtsapi32.dll")] private static extern bool WTSUnRegisterSessionNotification(IntPtr hwnd);
    [DllImport("user32.dll")] private static extern IntPtr RegisterPowerSettingNotification(IntPtr recipient, ref Guid setting, int flags);
    [DllImport("user32.dll")] private static extern bool UnregisterPowerSettingNotification(IntPtr handle);
    [DllImport("user32.dll")] private static extern bool SystemParametersInfo(int action, int param, ref int value, int winIni);
#else
    public static void Start() { }
#endif
}
