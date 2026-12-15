using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

internal static class WinMacLauncher
{
    [STAThread]
    private static int Main()
    {
        try
        {
            string appDirectory = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "WinMac");
            Directory.CreateDirectory(appDirectory);

            string scriptPath = Path.Combine(appDirectory, "WinMac.ps1");
            using (Stream resource = Assembly.GetExecutingAssembly()
                .GetManifestResourceStream("WinMac.ps1"))
            {
                if (resource == null)
                {
                    throw new InvalidOperationException("The embedded WinMac script is missing.");
                }

                using (FileStream output = File.Create(scriptPath))
                {
                    resource.CopyTo(output);
                }
            }

            string powershell = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.System),
                @"WindowsPowerShell\v1.0\powershell.exe");
            ProcessStartInfo startInfo = new ProcessStartInfo();
            startInfo.FileName = powershell;
            startInfo.Arguments = "-NoProfile -STA -WindowStyle Hidden -File \"" + scriptPath + "\"";
            startInfo.UseShellExecute = false;
            startInfo.CreateNoWindow = true;
            startInfo.WindowStyle = ProcessWindowStyle.Hidden;

            using (Process process = Process.Start(startInfo))
            {
                if (process == null)
                {
                    throw new InvalidOperationException("Windows PowerShell could not be started.");
                }

                process.WaitForExit();
                if (process.ExitCode != 0)
                {
                    throw new InvalidOperationException(
                        "WinMac stopped with exit code " + process.ExitCode + ".");
                }
            }

            return 0;
        }
        catch (Exception exception)
        {
            MessageBox.Show(
                exception.Message,
                "WinMac",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            return 1;
        }
    }
}
