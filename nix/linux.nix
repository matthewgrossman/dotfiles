# Shared standalone Home Manager setup for non-NixOS Linux hosts, on top of
# common.nix. Each profile sets home.username and records its own flake in
# xdg.configFile."dotfiles/flake" for `renix`.
{ pkgs, ... }:
{
  imports = [ ./common.nix ];

  # Session variables and paths for Nix on a non-NixOS distribution.
  targets.genericLinux.enable = true;

  externalTools = {
    opencode.enable = true;
    pi.enable = true;
    codex.enable = true;
  };

  # Distributions don't always ship zsh; linux/setup.sh makes this the login shell.
  home.packages = [ pkgs.zsh ];
}
