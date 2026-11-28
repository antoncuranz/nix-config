{ config, ... }:

{
  home-manager.users."${config.system.primaryUser}".xdg.configFile."orca/managed-settings.json".text = builtins.toJSON {
    automaticUpdates = false;
    pluginUpdatePolicy = "manual";
  };
}
