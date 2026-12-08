{
  environment.systemPath = [ "/opt/homebrew/bin" ];
  homebrew = {
    enable = true;
    brews = [
      # keep-sorted start
      "mas"
      "media-control"
      "mole"
      # keep-sorted end
    ];
    casks = [
      # keep-sorted start
      "1password"
      "1password-cli"
      "alfred"
      "espanso"
      "ghostty"
      "hammerspoon"
      "hammerspoon/tap/hammerspoon2"
      "iina"
      "kitty"
      "meetingbar"
      "obsidian"
      "openlogi"
      "pocket-casts"
      "raindropio"
      "scoot"
      "spotify"
      "thingsmacsandboxhelper"
      "visual-studio-code"
      "vorssaint"
      "zen"
      # keep-sorted end
    ];
    # masApps = {
    #   "KiteTasks" = 6759640044;
    #   "PastePal" = 1503446680;
    #   "RunCat" = 1429033973;
    #   "Things" = 904280696;
    # };
    onActivation = {
      cleanup = "zap";
      upgrade = true;
    };
  };
}
