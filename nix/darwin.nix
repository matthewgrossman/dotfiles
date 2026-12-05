{
  config,
  pkgs,
  ...
}:
let
  primaryUser = config.system.primaryUser;
  homeDirectory = config.users.users.${primaryUser}.home;
in
{
  # Determinate Nix manages the Nix daemon and /etc/nix/nix.conf.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;

  programs.zsh.enable = true;

  # nix-darwin replaces Apple's /etc/zprofile, which defaulted LANG and ran
  # path_helper. Keep both behaviors, but append /etc/paths.d entries instead of
  # letting path_helper move system bins ahead of Nix.
  environment.extraInit = ''
    if [ -z "$LANG" ]; then
      export LANG=C.UTF-8
    fi
    for _f in /etc/paths.d/*; do
      [ -r "$_f" ] || continue
      while IFS= read -r _p || [ -n "$_p" ]; do
        case ":$PATH:" in
          *":$_p:"*) ;;
          *) [ -d "$_p" ] && PATH="$PATH:$_p" ;;
        esac
      done < "$_f"
    done
    unset _f _p
    export PATH
  '';

  # Expose zsh plugins installed via Home Manager under /etc/profiles/per-user/$USER/share.
  environment.pathsToLink = [
    "/share/zsh-autosuggestions"
    "/share/zsh-syntax-highlighting"
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.hack
    nerd-fonts.symbols-only
  ];

  # GUI apps and Mac App Store apps
  homebrew = {
    enable = true;
    taps = [
      "penso/tap"
    ];
    brews = [
      "mas"
    ];
    casks = [
      # Unblocks other logins
      "google-drive"
      "keepassxc"

      # System / privileged apps
      "docker-desktop"
      "zoom"

      # Essentials
      "alfred"
      "betterdisplay"
      "penso/tap/herdr-gpui"
      "zed"
      "firefox"
      "firefox@developer-edition"
      "google-chrome"
      "hammerspoon"
      "slack"
      "spotify"
      "todoist-app"
      "uhk-agent"
      "wezterm"

      # Other apps
      "chromedriver"
      "gcloud-cli"
      "visual-studio-code"
      "vlc"
    ];
    masApps = {
      Amphetamine = 937984704;
    };
  };

  # Declarative macOS defaults
  system.defaults = {
    NSGlobalDomain = {
      ApplePressAndHoldEnabled = false;
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled = false;
      AppleShowAllExtensions = true;
      "com.apple.mouse.tapBehavior" = 1;
    };

    dock = {
      autohide = true;
      mru-spaces = false;
      showAppExposeGestureEnabled = true;
    };

    finder = {
      FXPreferredViewStyle = "Nlsv";
      ShowPathbar = true;
      AppleShowAllFiles = true;
      FXEnableExtensionChangeWarning = false;
    };

    trackpad = {
      Clicking = true;
      TrackpadThreeFingerDrag = true;
    };

    CustomUserPreferences = {
      "com.apple.ActivityMonitor" = {
        UpdatePeriod = 1;
      };
      "org.hammerspoon.Hammerspoon" = {
        MJConfigFile = "${homeDirectory}/.config/hammerspoon/init.lua";
      };
    };
  };

  # Keep the Mac awake on AC power (mirrors `sudo pmset -c sleep 0`).
  system.activationScripts.postActivation.text = ''
    pmset -c sleep 0
  '';

  home-manager = {
    useGlobalPkgs = true;
    # Home Manager installs home.packages into ~/.nix-profile itself, so
    # `renix` can apply them without a full darwin-rebuild.
    useUserPackages = false;
    backupFileExtension = "hm-bak";
    users.${primaryUser} = {
      imports = [ ./common.nix ];

      # Self-updating tools installed outside nixpkgs (defined in nix/external-tools.nix).
      externalTools = {
        opencode.enable = true;
        pi.enable = true;
        codex.enable = true;
      };

      # macOS-specific CLI tools (shared tools live in common.nix).
      home.packages = with pkgs; [
        blueutil
        bun
        fswatch
        git-filter-repo
        glab
        graphviz
        imagemagick
        iproute2mac
        k9s
        kubernetes-helm
        lua-language-server
        m1ddc
        mise
        mkcert
        moreutils
        mosh
        ninja
        pandoc
        ty
        universal-ctags
        watch
        wireguard-tools
        yarn
        zellij
      ];
    };
  };
}
