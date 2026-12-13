# Linux-specific additions. Hosts import common separately.
{ pkgs, ... }:
{
  # Session variables and paths for Nix on a non-NixOS distribution.
  targets.genericLinux.enable = true;

  # setup.sh uses this as the login shell.
  home.packages = [ pkgs.zsh ];
}
