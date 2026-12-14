# Linux-specific additions. Hosts import common separately.
{ config, lib, pkgs, ... }:
{
  # Session variables and paths for Nix on a non-NixOS distribution.
  targets.genericLinux.enable = true;

  # Rex: the CLI, its terminfo entry, and a personal server as the systemd user
  # service `rex`. It stops at logout unless `loginctl enable-linger` was run.
  # init.lua stays ours (config/rex, linked in links.nix). No ssh guard: it needs
  # home-manager to own ~/.ssh/config; run `rex terminfo setup` instead if wanted.
  programs.rex = {
    enable = config.dotfiles.development;
    sshGuard = false;
  };
  services.rex.enable = config.dotfiles.development;

  # setup.sh makes Zsh the login shell even on non-development hosts.
  home.packages = [ pkgs.zsh ] ++ lib.optional config.dotfiles.development pkgs.herdr-core;
}
