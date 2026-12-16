using System.Text.Json;
using NetLanes.Core.Rules;

namespace NetLanes.Core.Storage;

/// <summary>Persisted service configuration.</summary>
public sealed record NetLanesConfig(
    bool GlobalEnabled,
    IReadOnlyList<AppRule> Rules)
{
    public static readonly NetLanesConfig Default = new(true, []);
}

/// <summary>Atomic JSON config reader/writer for %ProgramData%\NetLanes\config.json.</summary>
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
            "NetLanes",
            "config.json");
    }

    public NetLanesConfig Load()
    {
        try
        {
            if (!File.Exists(_filePath))
            {
                return NetLanesConfig.Default;
            }

            string json = File.ReadAllText(_filePath);
            NetLanesConfig? cfg = JsonSerializer.Deserialize<NetLanesConfig>(json, JsonOpts);
            return cfg is null
                ? NetLanesConfig.Default
                : cfg with { Rules = cfg.Rules ?? [] };
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException)
        {
            return NetLanesConfig.Default;
        }
    }

    public void Save(NetLanesConfig config)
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
