{ config, pkgs, ... }:

let
  linkDotfile = config.lib.custom.linkDotfile;

  # Forward a stable agent socket instead of $SSH_AUTH_SOCK. A persistent
  # ControlMaster keeps forwarding whatever $SSH_AUTH_SOCK it was started
  # with; in Rex that is a per-pane symlink that disappears when the pane
  # closes, silently breaking agent forwarding (and remote gcert) for every
  # later mux session. The symlink is refreshed lazily on every *.c ssh
  # invocation (Match final exec runs before ForwardAgent is stat()ed and
  # before the mux master is contacted or spawned), so it follows the agent
  # the user is actually using instead of racing launchd at boot.
  stableAgentSock = "~/.ssh/agent.sock";
  refreshAgentSock = pkgs.writeScript "refresh-ssh-agent-sock" ''
    #!/bin/sh
    s="$SSH_AUTH_SOCK"
    case "$s" in
      */rex/agent/*) s=$(/usr/bin/readlink -f "$s" 2>/dev/null) ;;
    esac
    [ -S "$s" ] || s=$(/bin/launchctl getenv SSH_AUTH_SOCK 2>/dev/null)
    [ -S "$s" ] && /bin/ln -snf "$s" "$HOME/.ssh/agent.sock"
    exit 0
  '';
in
{
  home.username = "maxcchuang";
  home.homeDirectory = "/Users/maxcchuang";

  home.packages = with pkgs; [
    minicom
    d2
  ];

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      # former default options
      "*" = {
        forwardAgent = false;
        addKeysToAgent = "no";
        compression = false;
        serverAliveInterval = 0;
        serverAliveCountMax = 3;
        hashKnownHosts = false;
        userKnownHostsFile = "~/.ssh/known_hosts";
        controlMaster = "no";
        controlPath = "~/.ssh/master-%r@%n:%p";
        controlPersist = "no";
      };
      "soft" = {
        hostname = "soft.madmaxieee.dev";
        port = 23231;
        identityFile = "${config.home.homeDirectory}/.ssh/id_ed25519";
      };
      "*.c" = {
        hostname = "%h.googlers.com";
        forwardAgent = stableAgentSock;
        # for remote sesh service
        LocalForward = [
          {
            host.address = "127.0.0.1";
            host.port = 8080;
            bind.address = "127.0.0.1";
            bind.port = 8080;
          }
        ];
        controlMaster = "auto";
        controlPath = "~/.ssh/master-%r@%n:%p";
        controlPersist = "yes";
        proxyCommand = "corp-ssh-helper -relay=sup-ssh-relay.corp.google.com --proxy-mode=grue -dst_username=%r %h %p";
      };
      # Rex's ssh tunnel (`ssh -N -L ...`) breaks under "*.c": with a running
      # ControlMaster it becomes a mux client and exits 0 at once, and the
      # 8080 LocalForward clashes with the master's. This alias doesn't match
      # "*.c", so it gets plain, unshared connections with no extra forwards.
      "maxcchuang.c.rex" = {
        hostname = "maxcchuang.c.googlers.com";
        forwardAgent = true;
        proxyCommand = "corp-ssh-helper -relay=sup-ssh-relay.corp.google.com --proxy-mode=grue -dst_username=%r %h %p";
      };
      # Exec-only block with no directives: it exists solely for the side
      # effect of refreshing agent.sock (see refreshAgentSock above).
      "refresh agent sock" = {
        header = ''Match originalhost *.c final exec "${refreshAgentSock}"'';
      };
      "auto gcert" = {
        match = ''host *.c.googlers.com exec  "find /var/run/ccache/sso-$USER/cookie ~/.sso/cookie -mmin -1200 2>/dev/null | grep -q . && gcertstatus --check_remaining=1h --nocheck_loas2 --quiet || gcert --noloas2"'';
      };
    };
  };

  xdg.configFile = {
    "sesh/sesh.toml".source = linkDotfile "sesh/sesh-maxcchuang-mac.toml";
    "herdr/herdr-sesh.toml".source = linkDotfile "herdr/herdr-sesh-maxcchuang-mac.toml";
    "rex/sesh.toml".source = linkDotfile "rex/sesh-maxcchuang-mac.toml";
  };

  programs.fish.functions = {
    cloudtop = ''
      if test (count $argv) -gt 1; and contains -- "$argv[1]" -e --exec
          set -f should_exec true
          set -f ssh_host $argv[2]
          set -f extra_args $argv[3..]
      else
          set -f should_exec false
          set -f ssh_host $argv[1]
          set -f extra_args $argv[2..]
      end

      if type -q autogcert
          autogcert $ssh_host
      end

      if $should_exec
          exec caffeinate -i ssh $ssh_host $extra_args
      else
          caffeinate -i ssh $ssh_host $extra_args
      end
    '';
  };

  home.sessionPath = [ "/usr/local/git/git-google/bin" ];

  imports = [
    ./lib.nix

    ./modules/mac.nix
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
    ./modules/mprocs.nix
    ./modules/starship.nix
    ./modules/television.nix
    ./modules/yazi.nix
    ./modules/zoxide.nix

    ./modules/git.nix
    (import ./modules/jujutsu.nix { })

    ./modules/clang-tools.nix
    ./modules/java.nix
    ./modules/mise.nix
    ./modules/python.nix
    ./modules/rust.nix
    ./modules/web-dev.nix

    ./modules/opencode.nix

    ./modules/window-management.nix

    # work related
    ./modules/adb.nix
    ./modules/git-google.nix
  ];
}
