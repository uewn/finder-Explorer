using MacExplorer.Models;

namespace MacExplorer.Services;

public interface IApplicationLauncherService
{
    Task OpenFileAsync(string filePath);
    Task OpenFilesAsync(IReadOnlyList<string> filePaths)
        => filePaths.Count == 1 ? OpenFileAsync(filePaths[0]) : Task.WhenAll(filePaths.Select(OpenFileAsync));

    Task OpenFileWithAppAsync(string filePath, string bundleIdentifier);
    Task OpenFilesWithAppAsync(IReadOnlyList<string> filePaths, string bundleIdentifier)
        => filePaths.Count == 1 ? OpenFileWithAppAsync(filePaths[0], bundleIdentifier) : Task.WhenAll(filePaths.Select(p => OpenFileWithAppAsync(p, bundleIdentifier)));

    Task OpenInTerminalAsync(string directoryPath);

    /// <summary>Opens the folder with a specific terminal emulator instead of the system default.</summary>
    Task OpenInTerminalAsync(string directoryPath, string bundleIdentifier)
        => OpenInTerminalAsync(directoryPath);

    /// <summary>
    /// Terminals that are actually installed, system Terminal first. Context menus always expose
    /// at least one entry so "open in terminal" never disappears from the right-click menu.
    /// Cheap to read: callers may query it while building a menu on the UI thread.
    /// </summary>
    IReadOnlyList<TerminalApplication> InstalledTerminalApplications
        => [TerminalApplication.SystemTerminal];

    Task OpenInEditorAsync(string path, string cliName, string bundleId);

    Task RevealInFinderAsync(string path);
    Task RevealInFinderAsync(IReadOnlyList<string> paths)
        => paths.Count == 1 ? RevealInFinderAsync(paths[0]) : Task.WhenAll(paths.Select(RevealInFinderAsync));
}
