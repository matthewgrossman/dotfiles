# Standalone Home Manager on non-NixOS Linux hosts, on top of common.nix.
{
  config,
  pkgs,
  ...
}:
{
  imports = [ ./common.nix ];

  # Session variables and paths for Nix on a non-NixOS distribution.
  targets.genericLinux.enable = true;

  externalTools = {
    opencode.enable = true;
    pi.enable = true;
  };

  # Distributions don't always ship zsh; linux/setup.sh makes this the login shell.
  home.packages = [ pkgs.zsh ];

  # Read by `renix` (config/zsh/functions.sh).
  xdg.configFile."dotfiles/flake".text =
    "${config.home.homeDirectory}/dotfiles#${config.home.username}";
}
