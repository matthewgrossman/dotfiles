# Personal-Linux-only additions on top of the shared nix/linux.nix.
{ config, ... }:
{
  # Read by `renix` (config/zsh/functions.sh).
  xdg.configFile."dotfiles/flake".text = "${config.home.homeDirectory}/dotfiles#linux";
}
