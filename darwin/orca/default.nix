{ config, lib, pkgs, ... }:

{
  options.orca.defaultTuiAgent = lib.mkOption {
    type = lib.types.str;
    default = "codex";
    description = "Default agent in Orca's agent picker.";
  };

  config.fonts.packages = [ pkgs.geist-font pkgs.jetbrains-mono ];

  config.home-manager.users."${config.system.primaryUser}".xdg.configFile."orca/managed-settings.json".text = builtins.toJSON {
    automaticUpdates = false;
    telemetry.optedIn = false;

    defaultTuiAgent = config.orca.defaultTuiAgent;
    # Orca enables agents absent from this list; extend it when new agents appear.
    disabledTuiAgents = [
      "claude-agent-teams" "codebuddy" "openclaude" "autohand" "opencode2" "mimo-code"
      "pi" "omp" "qoder" "qoder-cn" "antigravity" "aider" "goose" "amp" "kilo"
      "kiro" "crush" "aug" "cline" "codebuff" "freebuff" "command-code" "continue"
      "cursor" "droid" "kimi" "mistral-vibe" "qwen-code" "rovo" "hermes" "openclaw"
      "copilot" "grok" "devin" "ante" "trae" "muse" "zcode" "prime-agent" "dsh" "jcode"
    ];

    # pluginAppThemeLight = "match-terminal";
    # pluginAppThemeDark = "match-terminal";
    # leftSidebarAppearanceMode = "match-terminal";
    terminalFontFamily = "JetBrains Mono";
    terminalThemeDark = "custom:ghostty:github-dark";
    terminalThemeLight = "custom:ghostty:github-light-ghostty";
    terminalUseSeparateLightTheme = true;
    terminalCustomThemes = builtins.fromJSON (builtins.readFile ./themes.json);
    codeFontSmoothing = "native";
    editorLigatures = "auto";
    editorKeybindings = "vim";
  };
}
