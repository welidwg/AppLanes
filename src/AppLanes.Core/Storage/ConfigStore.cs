using System.Text.Json;
using AppLanes.Core.Rules;

namespace AppLanes.Core.Storage;

/// <summary>Persisted service configuration.</summary>
public sealed record AppLanesConfig(
    bool GlobalEnabled,
    IReadOnlyList<AppRule> Rules)
{
    public static readonly AppLanesConfig Default = new(true, []);
}

/// <summary>Atomic JSON config reader/writer for %ProgramData%\AppLanes\config.json.</summary>
public sealed class ConfigStore
{
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    private readonly string _filePath;

    public ConfigStore(string? filePath = null)
    {
        _filePath = filePath ?? Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData),
            "AppLanes",
            "config.json");
    }

    public AppLanesConfig Load()
    {
        try
        {
            if (!File.Exists(_filePath))
            {
                return AppLanesConfig.Default;
            }

            string json = File.ReadAllText(_filePath);
            AppLanesConfig? cfg = JsonSerializer.Deserialize<AppLanesConfig>(json, JsonOpts);
            return cfg is null
                ? AppLanesConfig.Default
                : cfg with { Rules = cfg.Rules ?? [] };
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException)
        {
            return AppLanesConfig.Default;
        }
    }

    public void Save(AppLanesConfig config)
    {
        ArgumentNullException.ThrowIfNull(config);

        string? dir = Path.GetDirectoryName(_filePath);
        if (!string.IsNullOrEmpty(dir))
        {
            Directory.CreateDirectory(dir);
        }

        string tmp = _filePath + ".tmp";
        string json = JsonSerializer.Serialize(config, JsonOpts);
        File.WriteAllText(tmp, json);
        File.Move(tmp, _filePath, overwrite: true);
    }
}
