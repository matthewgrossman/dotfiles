# Personal-Mac-only additions on top of the shared nix/darwin.nix.
{ config, ... }:
let
  primaryUser = config.system.primaryUser;
in
{
  # Read by `renix` (config/zsh/functions.sh).
  home-manager.users.${primaryUser}.xdg.configFile."dotfiles/flake".text =
    "${config.users.users.${primaryUser}.home}/dotfiles#darwin";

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
