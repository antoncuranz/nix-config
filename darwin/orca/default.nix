{ config, pkgs, ... }:

{
  fonts.packages = [ pkgs.geist-font pkgs.jetbrains-mono ];

  home-manager.users."${config.system.primaryUser}".xdg.configFile."orca/managed-settings.json".text = builtins.toJSON {
    automaticUpdates = false;
    telemetry.optedIn = false;

    defaultTuiAgent = "codex";
    # Orca enables agents absent from this list; extend it when new agents appear.
    disabledTuiAgents = [
      "claude-agent-teams" "codebuddy" "openclaude" "autohand" "opencode2" "mimo-code"
      "pi" "omp" "qoder" "qoder-cn" "antigravity" "aider" "goose" "amp" "kilo"
      "kiro" "crush" "aug" "cline" "codebuff" "freebuff" "command-code" "continue"
      "cursor" "droid" "kimi" "mistral-vibe" "qwen-code" "rovo" "hermes" "openclaw"
      "copilot" "grok" "devin" "ante" "trae" "muse" "zcode" "prime-agent" "dsh" "jcode"
    ];

    theme = "system";
    uiLanguage = "system";
    appFontFamily = "Geist";
    pluginAppThemeLight = "match-terminal";
    pluginAppThemeDark = "match-terminal";
    leftSidebarAppearanceMode = "match-terminal";
    terminalFontFamily = "JetBrains Mono";
    terminalFontSize = 15;
    terminalFontWeight = 500;
    terminalFontWeightBold = 700;
    terminalLineHeight = 1;
    terminalCursorStyle = "block";
    terminalCursorBlink = true;
    terminalPaddingX = 14;
    terminalPaddingY = 7;
    terminalThemeDark = "custom:ghostty:github-dark";
    terminalThemeLight = "custom:ghostty:github-light-ghostty";
    terminalUseSeparateLightTheme = true;
    terminalCustomThemes = builtins.fromJSON (builtins.readFile ./themes.json);
  };
}
