{ pkgs, ... }:
{
  imports = [ ./common.nix ];

  # Rex: the CLI, its terminfo entry, and a personal server as the systemd user
  # service `rex`. It stops at logout unless `loginctl enable-linger` was run.
  # init.lua stays ours (config/rex, linked in common.nix). No ssh guard: it needs
  # home-manager to own ~/.ssh/config; run `rex terminfo setup` instead if wanted.
  programs.rex = {
    enable = true;
    sshGuard = false;
  };
  services.rex.enable = true;

  home.packages = with pkgs; [
    # On macOS, Herdr.app manages its own auto-updating ~/.local/bin/hc.
    herdr-core
  ];
}
