{ config, pkgs, ... }:

let
  linkDotfile = config.lib.custom.linkDotfile;
in
{
  home.username = "maxcchuang";
  home.homeDirectory = "/usr/local/google/home/maxcchuang";

  # Prevent mise from walking up to /google/src/cloud/<user>/mise, which looks
  # like a CitC client name and triggers slow remote srcfsd lookups.
  home.sessionVariables = {
    MISE_CEILING_PATHS = "/google/src/cloud/${config.home.username}";
  };

  home.packages = with pkgs; [
    # for terminfo
    ghostty
    kitty

    minicom
    patchelf
  ];

  xdg.configFile = {
    "herdr/herdr-sesh.toml".source = linkDotfile "herdr/herdr-sesh-maxcchuang.toml";
    "rex/sesh.toml".source = linkDotfile "rex/sesh-maxcchuang.toml";
  };

  programs.fish = {
    functions = {
      gcert = ''
        bash -c 'if [[ -n $TMUX ]]; then
                  eval "$(tmux show-environment -s)"
                fi
                command gcert "$@"' --'';
      __hg_or_git_abbr = {
        body = ''
          if pwd | grep -q '^/google/src/cloud' && type -q hg
            abbr -a -- g hg
          else
            abbr -a -- g git
          end
        '';
        onVariable = "PWD";
      };
      cjj = ''
        set -l root /google/src/cloud/$LOGNAME
        set -l ws (jj citc_list | fzf --height=50% --layout=reverse --prompt "⚡ ")
        and cd $root/$ws
      '';
    };
    interactiveShellInit = ''
      __hg_or_git_abbr
    '';
  };

  programs.zsh = {
    shellAliases = {
      gcert = ''
        bash -c 'if [[ -n $TMUX ]]; then
                  eval "$(tmux show-environment -s)"
                fi
                command gcert "$@"' --'';
    };
  };

  imports = [
    ./lib.nix

    ./modules/linux.nix
    ./modules/dev-basic-pkgs.nix

    ./modules/fish.nix
    ./modules/zsh.nix
    ./modules/nvim.nix
    ./modules/tmux.nix
    ./modules/zellij.nix
    ./modules/herdr.nix
    ./modules/rex.nix

    ./modules/scripts.nix

    ./modules/atuin.nix
    ./modules/starship.nix
    ./modules/television.nix
    ./modules/yazi.nix
    ./modules/zoxide.nix

    ./modules/git.nix
    (import ./modules/jujutsu.nix { use_system_binary = true; })

    ./modules/mise.nix
    ./modules/python.nix
    ./modules/rust.nix

    ./modules/opencode.nix

    # work related
    ./modules/adb.nix
    ./modules/git-google.nix
  ];
}
