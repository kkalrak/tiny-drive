using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Microsoft.Win32;

// Event handlers only signal the GUI timer. Mount operations run off the UI thread.
public sealed class DriveRecovery : IDisposable
{
    private int dirty;
    public DriveRecovery() {
        NetworkChange.NetworkAddressChanged += NetworkChanged;
        NetworkChange.NetworkAvailabilityChanged += AvailabilityChanged;
        SystemEvents.PowerModeChanged += PowerChanged;
    }
    private void NetworkChanged(object sender, EventArgs e) { Interlocked.Exchange(ref dirty, 1); }
    private void AvailabilityChanged(object sender, NetworkAvailabilityEventArgs e) { NetworkChanged(sender, e); }
    private void PowerChanged(object sender, PowerModeChangedEventArgs e) {
        if (e.Mode == PowerModes.Resume) NetworkChanged(sender, e);
    }
    public bool TakeChange() { return Interlocked.Exchange(ref dirty, 0) != 0; }
    public void Dispose() {
        NetworkChange.NetworkAddressChanged -= NetworkChanged;
        NetworkChange.NetworkAvailabilityChanged -= AvailabilityChanged;
        SystemEvents.PowerModeChanged -= PowerChanged;
    }
    public static Task<bool> Refresh(int port, string auth) {
        return Task.Run(() => {
            try {
                var req = (HttpWebRequest)WebRequest.Create("http://127.0.0.1:" + port + "/vfs/refresh");
                req.Method = "POST";
                req.Proxy = null;
                req.AllowAutoRedirect = false;
                req.Timeout = req.ReadWriteTimeout = 45000;
                req.Headers[HttpRequestHeader.Authorization] = auth;
                req.ContentLength = 0;
                using (var response = req.GetResponse())
                using (var reader = new StreamReader(response.GetResponseStream())) {
                    var json = new JavaScriptSerializer().Deserialize<Dictionary<string, Dictionary<string,string>>>(reader.ReadToEnd());
                    return json["result"].ContainsValue("OK");
                }
            } catch (WebException) { return false; }
              catch (IOException) { return false; }
        });
    }
}
