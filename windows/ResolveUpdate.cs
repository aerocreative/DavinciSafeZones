using System;
using System.IO;
using System.Reflection;
using System.Runtime.Versioning;
using System.Threading;
using System.Windows;

[assembly: AssemblyTitle("DavinciSafeZones update")]
[assembly: AssemblyProduct("DavinciSafeZones")]
[assembly: TargetFramework(".NETFramework,Version=v4.8")]

// DavinciSafeZones opens this in the background, because a script in Resolve would freeze Resolve
// while it waits for GitHub. It closes by itself when there is nothing newer.
static class Program
{
    [STAThread]
    static void Main()
    {
        bool first;
        string installer = null;
        using (new Mutex(true, "aerocreative.DavinciSafeZones.Update", out first))
        {
            if (!first) return;
            var application = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
            application.Startup += async delegate
            {
                installer = await Update.Ask("DavinciSafeZones", "v", AppDomain.CurrentDomain.BaseDirectory, null);
                application.Shutdown();
            };
            application.Run();
        }
        if (installer != null) Update.Install(installer);
    }
}
