{ dotfiles, ... }:
{
  imports = [ dotfiles.darwinModules.default ];
  home-manager.users.mg.imports = [
    dotfiles.homeManagerModules.common
    dotfiles.homeManagerModules.development
  ];

  system.primaryUser = "mg";
  system.stateVersion = 6;
  users.users.mg.home = "/Users/mg";

  homebrew.casks = [
    "balenaetcher"
    "discord"
    "hermes-desktop"
    "ollama-app"
    "signal"
    "sonos"
    "tailscale-app"
    "zen"
  ];
}
