{
  use_system_binary ? false,
}:
{ config, pkgs, ... }:

let
  linkDotfile = config.lib.custom.linkDotfile;
in
rec {
  home.packages =
    with pkgs;
    pkgs.lib.optional (!use_system_binary) jujutsu
    ++ [
      # diff pagers
      delta
      hunk

      # fix tools
      keep-sorted
      nixfmt
      oxfmt
      prettierd
      ruff
      shfmt
      stylua
      taplo

      # other tools
      lazyjj
    ];

  xdg.configFile = {
    "jj/config.toml".source = linkDotfile "jujutsu/config.toml";
    "jj/conf.d".source = linkDotfile "jujutsu/conf.d";
    # default oxfmt config for projects without one, used by jj fix and conform.nvim
    "oxfmt/oxfmtrc.json".source = linkDotfile "oxfmt/oxfmtrc.json";
  };

  programs.fish.shellAbbrs = {
    j = "jj";
    jg = "jj git";
    lj = "lazyjj";
  };

  programs.git.settings = {
    # Override system-level `feature.experimental = true` which defaults new repos to reftable on git 2.45+
    # JJ do not work with the experimental reftable format yet
    init.defaultRefFormat = "files";
  };

  programs.zsh = {
    zsh-abbr.abbreviations = programs.fish.shellAbbrs;
  };
}
