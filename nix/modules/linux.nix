# Linux-specific additions. Hosts import common separately.
{ pkgs, ... }:
{
  # Session variables and paths for Nix on a non-NixOS distribution.
  targets.genericLinux.enable = true;

  externalTools = {
    opencode.enable = true;
    pi.enable = true;
    codex.enable = true;
  };

  # Rex: the CLI, its terminfo entry, and a personal server as the systemd user
  # service `rex`. It stops at logout unless `loginctl enable-linger` was run.
  # init.lua stays ours (config/rex, linked in links.nix). No ssh guard: it needs
  # home-manager to own ~/.ssh/config; run `rex terminfo setup` instead if wanted.
  programs.rex = {
    enable = true;
    sshGuard = false;
  };
  services.rex.enable = true;

  home.packages = with pkgs; [
    # On macOS, Herdr.app manages its own auto-updating ~/.local/bin/hc.
    herdr-core
    # Distributions don't always ship zsh; setup.sh makes this the login shell.
    zsh
  ];
}
