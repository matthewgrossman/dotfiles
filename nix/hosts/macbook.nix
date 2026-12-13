{ dotfiles, ... }:
{
  imports = [
    dotfiles.darwinModules.default
    dotfiles.darwinModules.preferences
    dotfiles.darwinModules.terminals
    dotfiles.darwinModules.apps
  ];
  home-manager.users.mg.imports = [
    dotfiles.homeManagerModules.common
    dotfiles.homeManagerModules.shell
    dotfiles.homeManagerModules.development
    dotfiles.homeManagerModules.operations
    dotfiles.homeManagerModules.agents
  ];

  system.primaryUser = "mg";
  system.stateVersion = 6;
  users.users.mg.home = "/Users/mg";

  homebrew.casks = [
    "balenaetcher"
    "discord"
    "ollama-app"
    "signal"
    "sonos"
    "tailscale-app"
    "zen"
  ];
}
