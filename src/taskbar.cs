using System;
using System.Runtime.InteropServices;

public static class TinyDriveTaskbar
{
    private const string AppId = "TinyDrive.Desktop";
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    public static extern void SetCurrentProcessExplicitAppUserModelID(string id);

    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    private struct Key { public Guid format; public uint id; }

    // PROPVARIANT is 24 bytes in this Windows x64 application.
    [StructLayout(LayoutKind.Explicit, Size = 24)]
    private struct Variant {
        [FieldOffset(0)] public ushort type;
        [FieldOffset(8)] public IntPtr text;
    }

    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"),
     InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IPropertyStore {
        void GetCount(out uint count);
        void GetAt(uint index, out Key key);
        void GetValue(ref Key key, out Variant value);
        void SetValue(ref Key key, ref Variant value);
        void Commit();
    }

    [DllImport("shell32.dll", PreserveSig = false)]
    private static extern void SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid iid,
        [MarshalAs(UnmanagedType.Interface)] out IPropertyStore store);

    public static void Initialize() { SetCurrentProcessExplicitAppUserModelID(AppId); }

    private static void Set(IPropertyStore store, uint id, string text) {
        Key key = new Key { format = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"), id = id };
        Variant value = new Variant { type = 31, text = Marshal.StringToCoTaskMemUni(text) };
        try { store.SetValue(ref key, ref value); }
        finally { Marshal.FreeCoTaskMem(value.text); }
    }

    public static void Apply(IntPtr hwnd, string executable) {
        Guid iid = typeof(IPropertyStore).GUID;
        IPropertyStore store;
        SHGetPropertyStoreForWindow(hwnd, ref iid, out store);
        try {
            Set(store, 2, "\"" + executable + "\" gui");
            Set(store, 3, executable + ",0");
            Set(store, 4, "Tiny Drive");
            Set(store, 5, AppId);
            store.Commit();
        } finally { Marshal.ReleaseComObject(store); }
    }
}
