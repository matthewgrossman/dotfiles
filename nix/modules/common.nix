{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./development.nix
    ./links.nix
  ];

  home.username = lib.mkDefault "mg";
  home.homeDirectory = lib.mkDefault (
    if pkgs.stdenv.hostPlatform.isDarwin then
      "/Users/${config.home.username}"
    else
      "/home/${config.home.username}"
  );
  home.stateVersion = lib.mkDefault "25.05";

  programs.home-manager.enable = true;

  # Don't auto-restart user services on switch so OpenCode can run `home-manager switch`
  # without killing its own running session; restart manually when ready.
  systemd.user.startServices = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (lib.mkDefault "suggest");

  # Interactive SSH essentials, including the tools used by Zsh and Git.
  home.packages = with pkgs; [
    bat
    curl
    delta
    fd
    fzf
    git
    htop
    jq
    ncdu
    neovim
    ripgrep
    rsync
    tmux
    tree
    unzip
    wget
    zsh-autosuggestions
    zsh-syntax-highlighting
  ];
}
