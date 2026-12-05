{
  config,
  pkgs,
  custom,
  ...
}:

let
  nixConfigPath = config.lib.custom.nixConfigPath;
  linkDotfile = config.lib.custom.linkDotfile;
  profile = custom.profile;
in
{
  home.packages = with pkgs; [ jq ];

  home.sessionPath = [ "${nixConfigPath}/dotfiles/script-kitty" ];

  home.file = {
    ".hammerspoon".source = linkDotfile "hammerspoon";

    # hack to make hammerspoon find nix binaries
    "nix-config/dotfiles/hammerspoon/nix_path.lua".text = ''
      NIX_PATH = "${config.home.profileDirectory}/bin:/run/current-system/sw/bin"
    '';

    "nix-config/dotfiles/hammerspoon/extra_config.lua".source =
      linkDotfile "hammerspoon/extra_config-${profile}.lua";

    # hack to make hammerspoon 2 find nix binaries
    "nix-config/dotfiles/hammerspoon2/nix_path.js".text = ''
      module.exports = "${config.home.profileDirectory}/bin:/run/current-system/sw/bin";
    '';

    "nix-config/dotfiles/hammerspoon2/extra_config.js".source =
      linkDotfile "hammerspoon2/extra_config-${profile}.js";
  };

  xdg.configFile = {
    "Hammerspoon2".source = linkDotfile "hammerspoon2";
    "skhd".source = linkDotfile "skhd";
    "yabai".source = linkDotfile "yabai";
    "aerospace".source = linkDotfile "aerospace";
    "sketchybar".source = linkDotfile "sketchybar";
  };

  imports = [ ./television.nix ];
}
