{ config, osConfig, ... }:

let
  link = path: config.lib.file.mkOutOfStoreSymlink "${config.repoPath}/config/hypr/${path}";
in
{
  home.file = {
    # Keep the hand-written Hyprland configuration directly editable.
    ".config/hypr/hyprland.lua".source = link "hyprland.lua";
    # This host's monitor layout, loaded by hyprland.lua as require("host").
    ".config/hypr/host.lua" = {
      source = link "hosts/${osConfig.networking.hostName}.lua";
      # Replace a hand-made link left from before this was managed.
      force = true;
    };
  };
}
