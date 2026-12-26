using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Windows.Forms;

internal static class XiaomiMonitorLauncher
{
    private const string Title = "Xiaomi Sound Outdoor Monitor";

    [STAThread]
    private static void Main()
    {
        try
        {
            string folder = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(folder, "XiaomiMonitor.ps1");
            if (!File.Exists(script))
                throw new FileNotFoundException("Coloque o executável na mesma pasta de XiaomiMonitor.ps1.", script);

            string powershell = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
            if (!File.Exists(powershell))
                throw new FileNotFoundException("Windows PowerShell 5.1 não foi localizado.", powershell);

            var errors = new StringBuilder();
            var start = new ProcessStartInfo
            {
                FileName = powershell,
                Arguments = "-NoProfile -STA -ExecutionPolicy RemoteSigned -File \"" + script + "\"",
                WorkingDirectory = folder,
                UseShellExecute = false,
                CreateNoWindow = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            using (var process = new Process { StartInfo = start })
            {
                process.OutputDataReceived += delegate { }; // Drain stdout.
                process.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs e)
                {
                    if (e.Data == null) return;
                    lock (errors)
                    {
                        if (errors.Length < 4000) errors.AppendLine(e.Data);
                    }
                };
                if (!process.Start()) throw new InvalidOperationException("Não foi possível iniciar o monitor.");
                process.BeginOutputReadLine();
                process.BeginErrorReadLine();
                process.WaitForExit();
                if (process.ExitCode != 0)
                {
                    string detail;
                    lock (errors) detail = errors.ToString();
                    MessageBox.Show("O monitor encerrou com código " + process.ExitCode +
                        (detail.Length > 0 ? "\n\n" + detail : ""), Title, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                }
            }
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, Title, MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }
}
