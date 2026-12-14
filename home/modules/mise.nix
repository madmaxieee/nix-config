{ pkgs, lib, ... }:
let
  mise_setup_script = pkgs.writeShellScriptBin "mise_setup" ''
    export PATH="${lib.makeBinPath [ pkgs.curl ]}:$PATH"
    ${lib.getExe pkgs.mise} install
  '';
in
rec {
  programs.mise = {
    enable = true;
    globalConfig = {
      settings = {
        experimental = true;
      };
    };
  };

  programs.mise.enableFishIntegration = false;
  programs.fish.interactiveShellInit = ''
    # Run activate outside CitC: mise walks CWD ancestors even for --no-hook-env
    if string match -q "/google/src/cloud*" "$PWD"
      sh -c 'cd "$HOME" && exec "$@"' _ ${lib.getExe pkgs.mise} activate fish --no-hook-env | source
    else
      ${lib.getExe pkgs.mise} activate fish --no-hook-env | source
    end

    function __mise_env_eval --description 'Update mise environment when changing directories'
      string match -q "/google/src/cloud*" "$PWD"; and return
      ${lib.getExe pkgs.mise} hook-env --shell-pid $fish_pid -s fish $argv | source
    end

    function __mise_cd_hook --on-variable PWD --description 'Update mise environment when changing directories'
      __mise_env_eval
    end

    function __mise_env_eval_on_prompt --on-event fish_prompt --description 'Update mise environment when changing directories'
      if set -q __mise_skip_first_prompt_pwd
        set -l activate_pwd "$__mise_skip_first_prompt_pwd"
        set -e __mise_skip_first_prompt_pwd
        if test "$PWD" = "$activate_pwd"
          return
        end
      end

      __mise_env_eval
    end

    __mise_env_eval --force
    set -g __mise_skip_first_prompt_pwd "$PWD"
  '';

  programs.fish.shellAbbrs = {
    ms = lib.mkDefault "mise";
  };

  programs.zsh.zsh-abbr.abbreviations = programs.fish.shellAbbrs;

  programs.git.ignores = [ "mise.local.toml" ];

  home.activation = {
    mise_setup = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${lib.getExe mise_setup_script}
    '';
  };
}
