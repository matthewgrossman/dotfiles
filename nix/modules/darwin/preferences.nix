{ lib, ... }:
{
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
    };
  };

  # Keep the Mac awake on AC power (mirrors `sudo pmset -c sleep 0`).
  system.activationScripts.postActivation.text = lib.mkBefore ''
    pmset -c sleep 0
  '';
}
