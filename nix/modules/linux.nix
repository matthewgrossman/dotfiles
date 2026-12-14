# Linux-specific additions. Hosts import common separately.
{ pkgs, ... }:
{
  # Session variables and paths for Nix on a non-NixOS distribution.
  targets.genericLinux.enable = true;

  # setup.sh makes Zsh the login shell even on non-development hosts.
  home.packages = [ pkgs.zsh ];
}
