using System.Diagnostics;
using MacExplorer.Models;
using MacExplorer.Services;
using MacExplorer.Services.Impl;

namespace MacExplorer.Platforms.MacCatalyst.Services;

public class MacApplicationLauncherService : IApplicationLauncherService
{
    private readonly HomeWorkspaceService? _homeWorkspace;

    public MacApplicationLauncherService(HomeWorkspaceService? homeWorkspace = null)
        => _homeWorkspace = homeWorkspace;

    public Task OpenFileAsync(string filePath)
        => OpenFilesAsync([filePath]);

    public async Task OpenFilesAsync(IReadOnlyList<string> filePaths)
    {
        var validPaths = filePaths.Where(p => !string.IsNullOrWhiteSpace(p)).Distinct().ToArray();
        if (validPaths.Length == 0) return;
        foreach (var path in validPaths)
        {
            DirectoryAccess.Current.EnsureAccess(path);
            _ = _homeWorkspace?.RecordUseAsync(path);
        }

        if (DistributionChannel.IsAppStore)
        {
            Platforms.MacOS.MacSandboxNative.OpenFiles(validPaths);
        }
        else
        {
            await RunAsync("/usr/bin/open", validPaths);
        }
    }

    public Task OpenFileWithAppAsync(string filePath, string bundleIdentifier)
        => OpenFilesWithAppAsync([filePath], bundleIdentifier);

    public async Task OpenFilesWithAppAsync(IReadOnlyList<string> filePaths, string bundleIdentifier)
    {
        var validPaths = filePaths.Where(p => !string.IsNullOrWhiteSpace(p)).Distinct().ToArray();
        if (validPaths.Length == 0) return;
        foreach (var path in validPaths)
        {
            DirectoryAccess.Current.EnsureAccess(path);
            _ = _homeWorkspace?.RecordUseAsync(path);
        }

        if (DistributionChannel.IsAppStore)
        {
            Platforms.MacOS.MacSandboxNative.OpenFiles(validPaths, bundleIdentifier);
        }
        else
        {
            var args = new string[validPaths.Length + 2];
            args[0] = "-b";
            args[1] = bundleIdentifier;
            Array.Copy(validPaths, 0, args, 2, validPaths.Length);
            await RunAsync("/usr/bin/open", args);
        }
    }

    public Task OpenInTerminalAsync(string directoryPath)
        => OpenInTerminalAsync(directoryPath, BuiltInOpenWithActions.TerminalBundleId);

    public async Task OpenInTerminalAsync(string directoryPath, string bundleIdentifier)
    {
        var target = ResolveTerminalDirectory(directoryPath);
        if (target == null) return;

        DirectoryAccess.Current.EnsureAccess(target);

        var terminal = string.IsNullOrWhiteSpace(bundleIdentifier)
            ? BuiltInOpenWithActions.TerminalBundleId
            : bundleIdentifier;

        if (DistributionChannel.IsAppStore)
        {
            // Sandboxed builds cannot spawn /usr/bin/open. Handing the folder URL to
            // LaunchServices is exactly what `open -a Terminal <folder>` does.
            Platforms.MacOS.MacSandboxNative.OpenFiles([target], terminal);
            return;
        }

        var applicationPath = Platforms.MacOS.MacSandboxNative.ApplicationPath(terminal);
        var application = string.IsNullOrWhiteSpace(applicationPath)
            ? (terminal == BuiltInOpenWithActions.TerminalBundleId
                ? BuiltInOpenWithActions.TerminalDisplayName
                : terminal)
            : applicationPath;
        await RunAsync("/usr/bin/open", "-a", application, target);
    }

    private static string? ResolveTerminalDirectory(string path)
    {
        if (string.IsNullOrWhiteSpace(path)) return null;
        if (Directory.Exists(path)) return path;
        var parent = Path.GetDirectoryName(Path.TrimEndingDirectorySeparator(path));
        return !string.IsNullOrEmpty(parent) && Directory.Exists(parent) ? parent : null;
    }

    private static readonly string[] TerminalProbeOrder =
        [BuiltInOpenWithActions.TerminalBundleId, BuiltInOpenWithActions.ITermBundleId];

    private static IReadOnlyList<TerminalApplication>? _terminalCache;
    private static DateTime _terminalCacheExpiresUtc;
    private static readonly object TerminalCacheLock = new();

    public IReadOnlyList<TerminalApplication> InstalledTerminalApplications
    {
        get
        {
            lock (TerminalCacheLock)
            {
                if (_terminalCache != null && DateTime.UtcNow < _terminalCacheExpiresUtc)
                    return _terminalCache;
            }

            var detected = DetectInstalledTerminals();
            lock (TerminalCacheLock)
            {
                _terminalCache = detected;
                // Picking up a freshly installed terminal should not require an app restart.
                _terminalCacheExpiresUtc = DateTime.UtcNow.AddSeconds(30);
            }
            return detected;
        }
    }

    private static IReadOnlyList<TerminalApplication> DetectInstalledTerminals()
    {
        var terminals = new List<TerminalApplication>();
        foreach (var bundleId in TerminalProbeOrder)
        {
            bool installed;
            try
            {
                installed = !string.IsNullOrWhiteSpace(
                    Platforms.MacOS.MacSandboxNative.ApplicationPath(bundleId));
            }
            catch
            {
                // A native probe failure must never remove the terminal entry itself.
                installed = bundleId == BuiltInOpenWithActions.TerminalBundleId;
            }
            if (!installed) continue;

            terminals.Add(bundleId == BuiltInOpenWithActions.TerminalBundleId
                ? TerminalApplication.SystemTerminal
                : TerminalApplication.ITerm);
        }

        if (terminals.Count == 0) terminals.Add(TerminalApplication.SystemTerminal);
        return terminals;
    }

    public Task RevealInFinderAsync(string filePath)
        => RevealInFinderAsync([filePath]);

    public Task RevealInFinderAsync(IReadOnlyList<string> filePaths)
    {
        var validPaths = filePaths.Where(p => !string.IsNullOrWhiteSpace(p)).Distinct().ToArray();
        if (validPaths.Length == 0) return Task.CompletedTask;
        foreach (var path in validPaths)
            DirectoryAccess.Current.EnsureAccess(path);

        if (!DistributionChannel.IsAppStore)
        {
            var args = new string[validPaths.Length + 1];
            args[0] = "-R";
            Array.Copy(validPaths, 0, args, 1, validPaths.Length);
            return RunAsync("/usr/bin/open", args);
        }

        Platforms.MacOS.MacSandboxNative.RevealFiles(validPaths);
        return Task.CompletedTask;
    }

    public async Task OpenInEditorAsync(string path, string cliName, string bundleId)
    {
        DirectoryAccess.Current.EnsureAccess(path);
        if (DistributionChannel.SupportsSystemIntegration && !string.IsNullOrWhiteSpace(cliName))
        {
            var cliPath = new[] { "/opt/homebrew/bin", "/usr/local/bin" }
                .Select(directory => Path.Combine(directory, cliName))
                .FirstOrDefault(File.Exists);
            if (cliPath != null)
            {
                await RunAsync(cliPath, path);
                _ = _homeWorkspace?.RecordUseAsync(path);
                return;
            }
        }

        await OpenFileWithAppAsync(path, bundleId);
    }

    private static async Task RunAsync(string fileName, params string[] arguments)
    {
        var startInfo = new ProcessStartInfo
        {
            FileName = fileName,
            UseShellExecute = false,
            RedirectStandardError = true,
            CreateNoWindow = true
        };
        foreach (var argument in arguments)
            startInfo.ArgumentList.Add(argument);

        using var process = Process.Start(startInfo)
            ?? throw new InvalidOperationException($"无法启动 {fileName}");
        var errorTask = process.StandardError.ReadToEndAsync();
        await process.WaitForExitAsync();
        var error = await errorTask;
        if (process.ExitCode != 0)
            throw new InvalidOperationException(string.IsNullOrWhiteSpace(error)
                ? $"{fileName} 退出代码 {process.ExitCode}"
                : error.Trim());
    }
}
