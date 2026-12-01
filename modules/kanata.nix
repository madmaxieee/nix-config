# Kanata on macOS: installs the Karabiner DriverKit VirtualHIDDevice driver
# matching `cfg.package`, and runs both the driver daemon and kanata as root
# launchd daemons.
#
# One-time manual steps after the first `darwin-rebuild switch`:
#   1. System Settings → General → Login Items & Extensions → Driver Extensions:
#      enable `.Karabiner-VirtualHIDDevice-Manager`.
#   2. System Settings → Privacy & Security → Input Monitoring AND
#      Accessibility: add the kanata binary
#      (`readlink -f /run/current-system/sw/bin/kanata`). Needs to be redone
#      whenever the kanata store path changes.
#
# The config lives in dotfiles/ and is linked (out of store) to
# ~/.config/kanata/kanata.kbd for the primary user, so edits take effect on a
# kanata reload (`lrld` action) without a rebuild. It is still validated with
# `kanata --check` at build time.
#
# Logs: /var/log/kanata.log, /var/log/karabiner-vhid-daemon.log
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.kanata;

  user = config.system.primaryUser;
  liveConfig = "${config.home-manager.users.${user}.xdg.configHome}/kanata/kanata.kbd";

  driver = cfg.package.darwinDriver;
  driverVersion = driver.version;
  driverPkg = "${driver.src}/dist/Karabiner-DriverKit-VirtualHIDDevice-${driverVersion}.pkg";
  pkgId = "org.pqrs.Karabiner-DriverKit-VirtualHIDDevice";

  managerApp = "/Applications/.Karabiner-VirtualHIDDevice-Manager.app";
  supportDir = "/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice";
  vhidDaemon = "${supportDir}/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon";

  # Validate the config at build time so a typo fails the rebuild instead of
  # leaving the keyboard unmapped.
  checkedConfig =
    pkgs.runCommand "kanata-config-check"
      {
        nativeBuildInputs = [ cfg.package ];
        src = ../dotfiles + "/${cfg.configFile}";
      }
      ''
        kanata --check --cfg "$src"
        touch "$out"
      '';
in
{
  options.services.kanata = {
    enable = lib.mkEnableOption "kanata keyboard remapper";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.kanata;
      defaultText = lib.literalExpression "pkgs.kanata";
      example = lib.literalExpression "pkgs.kanata-with-cmd";
      description = ''
        Kanata package. Must expose `passthru.darwinDriver`, the
        Karabiner-DriverKit-VirtualHIDDevice build its IPC protocol matches.
      '';
    };

    configFile = lib.mkOption {
      type = lib.types.str;
      default = "kanata/kanata.kbd";
      description = ''
        Kanata `.kbd` config, relative to `dotfiles/`. Linked with
        `linkDotfile` to `~/.config/kanata/kanata.kbd` of the primary user.
      '';
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "--port"
        "10000"
      ];
      description = "Extra command line arguments passed to kanata.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    home-manager.users.${user} =
      { config, ... }:
      {
        xdg.configFile."kanata/kanata.kbd".source = config.lib.custom.linkDotfile cfg.configFile;
      };

    # Install the driver before launchd daemons are (re)loaded, using Apple's
    # installer on the official signed .pkg. Copying the app out of the Nix
    # store makes sysextd reject the extension ("code signature invalid").
    system.activationScripts.preActivation.text = ''
      # config validated by ${checkedConfig}; referencing it fails the rebuild on errors
      echo "setting up Karabiner DriverKit VirtualHIDDevice ${driverVersion}..." >&2

      # `|| true`: no receipt (first install) must not abort under set -e/pipefail.
      installed="$( { /usr/sbin/pkgutil --pkg-info ${pkgId} 2>/dev/null || true; } | /usr/bin/awk '/^version:/ { print $2 }')"
      if [ "$installed" != "${driverVersion}" ]; then
        echo "installing VirtualHIDDevice driver (was: ''${installed:-none})" >&2
        rm -rf "${managerApp}" "${supportDir}"

        /usr/sbin/installer -pkg "${driverPkg}" -target /
        # Restart the daemon on the new binary if it's already loaded. (Don't
        # bootout: launchd setup only reloads daemons whose plist changed.)
        /bin/launchctl kickstart -k system/org.nixos.karabiner-vhid-daemon 2>/dev/null || true
        # `activate` blocks until the user approves the extension, so run it in
        # the background instead of stalling darwin-rebuild.
        echo "approve the driver in System Settings → General → Login Items & Extensions → Driver Extensions" >&2
        "${managerApp}/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager" activate >/dev/null 2>&1 &
      fi
    '';

    # kanata.kbd maps Caps Lock to F18. Bind F18 to "Select the previous input
    # source" (symbolic hotkey 60). `-dict-add` only replaces that one entry.
    # Parameters: no character (65535), keycode 79 (F18), function-key flag.
    system.activationScripts.postActivation.text = ''
      echo "binding F18 to 'Select the previous input source'..." >&2
      /usr/bin/sudo -u ${user} /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 60 \
        '<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>79</integer><integer>8388608</integer></array><key>type</key><string>standard</string></dict></dict>'
      /bin/launchctl asuser "$(/usr/bin/id -u ${user})" /usr/bin/sudo -u ${user} \
        /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u || true
    '';

    launchd.daemons.karabiner-vhid-daemon.serviceConfig = {
      Label = "org.nixos.karabiner-vhid-daemon";
      ProgramArguments = [ vhidDaemon ];
      RunAtLoad = true;
      KeepAlive = true;
      ProcessType = "Interactive";
      StandardOutPath = "/var/log/karabiner-vhid-daemon.log";
      StandardErrorPath = "/var/log/karabiner-vhid-daemon.log";
    };

    launchd.daemons.kanata.serviceConfig = {
      Label = "org.nixos.kanata";
      ProgramArguments = [
        (lib.getExe cfg.package)
        "--cfg"
        liveConfig
        "--no-wait"
        # Emergency exit (LCtrl+Space+Esc) exits 0 and stays stopped; any other
        # exit (e.g. driver not ready yet) gets restarted.
      ]
      ++ cfg.extraArgs;
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ProcessType = "Interactive";
      StandardOutPath = "/var/log/kanata.log";
      StandardErrorPath = "/var/log/kanata.log";
    };
  };
}
