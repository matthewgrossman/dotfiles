{ config, pkgs, ... }:
let
  user = config.system.primaryUser;
in
{
  home-manager.users.${user} = { config, lib, ... }: {
    xdg.configFile = (import ../../lib/links.nix { inherit config lib; }).directories [ "hammerspoon" ];
  };
  system.defaults.CustomUserPreferences."org.hammerspoon.Hammerspoon".MJConfigFile =
    "${config.users.users.${user}.home}/.config/hammerspoon/init.lua";

  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.hack
    nerd-fonts.symbols-only
  ];

  # GUI apps and Mac App Store apps
  homebrew = {
    enable = true;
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
      "zed"
      "firefox"
      "firefox@developer-edition"
      "google-chrome"
      "hammerspoon"
      "slack"
      "spotify"
      "todoist-app"
      "uhk-agent"

      # Other apps
      "chromedriver"
      "gcloud-cli"
      "vlc"
    ];
    masApps = {
      Amphetamine = 937984704;
    };
  };
}
