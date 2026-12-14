{
  wm ? "yabai",
}:
{ pkgs, lib, ... }:

let
  sketchybarAppFontLua = pkgs.lua55Packages.toLuaModule (
    pkgs.runCommand "sketchybar-app-font-lua" { } ''
      install -Dm644 "${pkgs.sketchybar-app-font}/lib/sketchybar-app-font/icon_map.lua" \
        "$out/share/lua/${pkgs.lua55Packages.lua.luaversion}/sketchybar_app_font_icon_map.lua"
    ''
  );
in
{
  imports =
    lib.optional (wm == "yabai") ./yabai.nix ++ lib.optional (wm == "aerospace") ./aerospace.nix;

  environment.systemPackages = [ pkgs.sketchybar ];

  services.jankyborders = {
    enable = true;
    active_color = "0xaae1e3e4";
    inactive_color = "0x00494d64";
    width = 3.0;
  };

  services.sketchybar = {
    enable = true;
    package = pkgs.sketchybar;
    extraPackages = [
      (pkgs.lua55Packages.lua.withPackages (ps: [
        pkgs.sbarlua
        sketchybarAppFontLua
      ]))
      pkgs.jq
    ];
  };

  homebrew.casks = [ "hammerspoon/tap/hammerspoon2" ];

  fonts.packages = [
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.sketchybar-app-font
  ];
}
