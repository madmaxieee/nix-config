{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew = {
      url = "github:zhaofengli-wip/nix-homebrew";
      inputs.brew-src.follows = "brew-src";
    };
    brew-src = {
      url = "github:Homebrew/brew/7.0.11";
      flake = false;
    };

    hammerspoon-tap = {
      url = "github:Hammerspoon/homebrew-tap";
      flake = false;
    };
    lab421-tap = {
      url = "github:lab421/homebrew-tap";
      flake = false;
    };
    madmaxieee-tap = {
      url = "github:madmaxieee/homebrew-tap";
      flake = false;
    };
    # for mediosz/swipeaerospace
    mediosz-tap = {
      url = "github:mediosz/homebrew-tap";
      flake = false;
    };
    taigikeyboard-tap = {
      url = "github:taigikeyboard/homebrew-tap";
      flake = false;
    };
    xcodesorg-made = {
      url = "github:XcodesOrg/homebrew-made";
      flake = false;
    };

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # for nixpkgs overlay
    neovim-nightly-overlay = {
      url = "github:nix-community/neovim-nightly-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    jj-starship = {
      url = "github:dmmulroy/jj-starship";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hunk = {
      url = "github:modem-dev/hunk";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sketchybar-app-font-src = {
      url = "github:kvndrsslr/sketchybar-app-font";
      flake = false;
    };

    # yazi plugins
    yazi-plugins = {
      url = "github:yazi-rs/plugins";
      flake = false;
    };
    lazygit-yazi = {
      url = "github:Lil-Dank/lazygit.yazi";
      flake = false;
    };
    what-size-yazi = {
      url = "github:madmaxieee/what-size.yazi";
      flake = false;
    };
    ouch-yazi = {
      url = "github:ndtoan96/ouch.yazi";
      flake = false;
    };
    tv-yazi = {
      url = "github:madmaxieee/tv.yazi";
      flake = false;
    };

    # fish plugins
    autopair-fish = {
      url = "github:jorgebucaran/autopair.fish";
      flake = false;
    };
    fzf-fish = {
      url = "github:patrickf1/fzf.fish";
      flake = false;
    };
    vipe-fish = {
      url = "github:madmaxieee/vipe.fish";
      flake = false;
    };

    # misc
    tokyonight = {
      url = "github:folke/tokyonight.nvim";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nix-darwin,
      nixpkgs,
      home-manager,
      nix-homebrew,
      ...
    }@inputs:

    let
      overlays = [
        inputs.neovim-nightly-overlay.overlays.default
        inputs.jj-starship.overlays.default
        (final: prev: {
          hunk = inputs.hunk.packages.${prev.stdenv.hostPlatform.system}.default;
        })
        (final: prev: {
          sketchybar-app-font = prev.sketchybar-app-font.overrideAttrs (old: {
            version = "nightly";
            src = inputs.sketchybar-app-font-src;
          });
        })
        (
          final: prev:
          prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
            # Fork releases with focus/workspace-bounce fixes (madmaxieee/AeroSpace#4, #6, #7).
            aerospace = prev.aerospace.overrideAttrs (
              finalAttrs: _: {
                version = "0.22.2-Beta-fork.2";
                src = prev.fetchzip {
                  url = "https://github.com/madmaxieee/AeroSpace/releases/download/v${finalAttrs.version}/AeroSpace-v${finalAttrs.version}.zip";
                  hash = "sha256-miGPjObj59MImql9WDVpBIeUz1bvVuW6RhN77bFvLr8=";
                };
              }
            );
            macism = prev.macism.overrideAttrs (old: {
              version = "4.0.0";
              src = prev.fetchFromGitHub {
                owner = "laishulu";
                repo = "macism";
                tag = "v4.0.0";
                hash = "sha256-kxqeaAr9gD43GBrz4pJi9yT3r6zf7IkF8Dcolz4s4eI=";
              };
              # nixpkgs carries commit 928f6f55 ("fix-version-check") for 3.0.10,
              # which is already merged in v4.0.0. Patch InputSourceManager.swift
              # so non-zh/ja/ko/vi input methods like TaigiKeyboard (`mul`) also
              # use the TSM-port path.
              patches = [ ./packages/macism-tsm-input-methods.patch ];
            });
          }
        )
      ];

      extraSpecialArgs = {
        inherit overlays;
        sources = {
          inherit (inputs) brew-src;
          inherit (inputs)
            yazi-plugins
            lazygit-yazi
            what-size-yazi
            ouch-yazi
            tv-yazi
            ;
          inherit (inputs) autopair-fish fzf-fish vipe-fish;
          inherit (inputs) tokyonight;
        };
      };

      taps = {
        "hammerspoon/homebrew-tap" = inputs.hammerspoon-tap;
        "lab421/homebrew-tap" = inputs.lab421-tap;
        "madmaxieee/homebrew-tap" = inputs.madmaxieee-tap;
        "mediosz/homebrew-tap" = inputs.mediosz-tap;
        "taigikeyboard/homebrew-tap" = inputs.taigikeyboard-tap;
        "xcodesorg/homebrew-made" = inputs.xcodesorg-made;
      };

      thirdPartyTapNames = map (name: {
        inherit name;
        trusted = true;
      }) (builtins.attrNames taps);

      brew_config =
        { username }:
        {
          nix-homebrew = {
            enable = true;
            enableRosetta = false;
            user = username;
            taps = taps;
            mutableTaps = false;
          };
        };

      darwin_config =
        { pkgs, ... }:
        {
          imports = [ ./modules/kanata.nix ];

          nixpkgs.config.allowUnfree = true;
          nixpkgs.overlays = overlays;

          environment.systemPackages = [
            pkgs.git
            pkgs.vim
            pkgs.fish
          ];

          environment.enableAllTerminfo = true;

          fonts.packages = [
            pkgs.nerd-fonts.symbols-only
            pkgs.victor-mono
          ];

          nix.settings = {
            experimental-features = [
              "nix-command"
              "flakes"
            ];
            download-buffer-size = 512 * 1024 * 1024;
            auto-optimise-store = true;
          };

          # sync with nix-homebrew taps to avoid warning
          homebrew.taps = thirdPartyTapNames;

          # Set Git commit hash for darwin-version.
          system.configurationRevision = self.rev or self.dirtyRev or null;

          # Used for backwards compatibility, please read the changelog before changing.
          # $ darwin-rebuild changelog
          system.stateVersion = 4;

          # The platform the configuration will be used on.
          nixpkgs.hostPlatform = "aarch64-darwin";

          security.pam.services.sudo_local.touchIdAuth = true;
          environment.etc."pam.d/sudo_local".text = ''
            # Written by nix-darwin
            auth       optional       ${pkgs.pam-reattach}/lib/pam/pam_reattach.so
            auth       sufficient     pam_tid.so
          '';

          system.defaults = {
            WindowManager = {
              EnableStandardClickToShowDesktop = false;
              StandardHideDesktopIcons = true;
            };
            finder = {
              AppleShowAllExtensions = true;
              AppleShowAllFiles = true;
            };
            dock = {
              autohide = true;
              showhidden = true;
              show-recents = false;
              mru-spaces = false;
              mineffect = "scale";
            };
            NSGlobalDomain = {
              AppleICUForce24HourTime = true;
              AppleInterfaceStyle = "Dark";
              NSWindowShouldDragOnGesture = true;
              # sets how long it takes before it starts repeating.
              # normal minimum is 15 (225 ms), maximum is 120 (1800 ms)
              InitialKeyRepeat = 15;
              # sets how fast it repeats once it starts.
              # normal minimum is 2 (30 ms), maximum is 120 (1800 ms)
              KeyRepeat = 3;
              ApplePressAndHoldEnabled = false;
            };
          };
          system.startup.chime = false;
        };

    in
    {
      darwinConfigurations."madmax-mbp" = nix-darwin.lib.darwinSystem {
        modules = [
          darwin_config
          (
            { pkgs, ... }:
            {
              system.primaryUser = "madmax";
              ids.gids.nixbld = 350;
              programs.zsh.enable = true;
              programs.fish.enable = true;
              environment.shells = [ pkgs.fish ];
              users.users.madmax = {
                home = "/Users/madmax";
                shell = pkgs.fish;
              };
            }
          )

          nix-homebrew.darwinModules.nix-homebrew
          (brew_config { username = "madmax"; })
          (import ./modules/madmax-brew.nix)

          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.madmax = import ./home/madmax-mbp.nix;
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = extraSpecialArgs // {
              custom = {
                profile = "personal";
              };
            };
          }

          (import ./modules/madmax-dock.nix {
            homeDirectory = "/Users/madmax";
          })

          (import ./modules/window-management { wm = "aerospace"; })

          { services.kanata.enable = true; }

          inputs.nix-index-database.darwinModules.nix-index
          { programs.nix-index-database.comma.enable = true; }
        ];
      };

      darwinConfigurations."maxcchuang-mac" = nix-darwin.lib.darwinSystem {
        modules = [
          darwin_config
          (
            { pkgs, ... }:
            {
              system.primaryUser = "maxcchuang";
              ids.gids.nixbld = 350;
              programs.zsh.enable = false;
              programs.bash.enable = false;
              programs.fish.enable = true;
              environment.shells = [ pkgs.fish ];
              users.users.maxcchuang = {
                home = "/Users/maxcchuang";
                shell = pkgs.fish;
              };
            }
          )

          nix-homebrew.darwinModules.nix-homebrew
          (brew_config { username = "maxcchuang"; })
          (import ./modules/maxcchuang-mac-brew.nix)

          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.maxcchuang = import ./home/maxcchuang-mac.nix;
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = extraSpecialArgs // {
              custom = {
                profile = "work";
              };
            };
          }

          (import ./modules/maxcchuang-mac-dock.nix {
            homeDirectory = "/Users/maxcchuang";
          })

          (import ./modules/window-management { wm = "aerospace"; })

          inputs.nix-index-database.darwinModules.nix-index
          { programs.nix-index-database.comma.enable = true; }
        ];
      };

      # vps homemanager config
      homeConfigurations."vps" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
          overlays = overlays;
        };

        extraSpecialArgs = extraSpecialArgs // {
          custom = {
            profile = "personal";
          };
        };

        modules = [ ./home/madmax-vps.nix ];
      };

      # cloudtop homemanager config
      homeConfigurations."maxcchuang" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
          overlays = overlays;
        };

        extraSpecialArgs = extraSpecialArgs // {
          custom = {
            profile = "work";
          };
        };

        modules = [
          ./home/maxcchuang.nix

          inputs.nix-index-database.homeModules.default
          { programs.nix-index-database.comma.enable = true; }
        ];
      };
    };
}
