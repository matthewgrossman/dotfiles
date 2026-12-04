# Personal-Mac-only additions on top of the shared nix/darwin.nix.
{ config, ... }:
{
  # Read by `renix` (config/zsh/functions.sh).
  environment.etc."renix-flake".text =
    "${config.users.users.${config.system.primaryUser}.home}/dotfiles#mac";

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
