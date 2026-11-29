namespace MacExplorer.Models;

/// <summary>
/// A terminal emulator that is installed on this Mac and can be opened at a folder.
/// </summary>
public sealed record TerminalApplication(string BundleId, string DisplayName, bool IsDefault)
{
    public static TerminalApplication SystemTerminal { get; } = new(
        BuiltInOpenWithActions.TerminalBundleId,
        BuiltInOpenWithActions.TerminalDisplayName,
        IsDefault: true);

    public static TerminalApplication ITerm { get; } = new(
        BuiltInOpenWithActions.ITermBundleId,
        BuiltInOpenWithActions.ITermDisplayName,
        IsDefault: false);
}
