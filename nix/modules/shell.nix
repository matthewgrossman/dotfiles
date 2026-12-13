{ config, lib, pkgs, ... }:
let
  links = import ../lib/links.nix { inherit config lib; };
in
{
  home.file.".zshenv".source = links.link "zsh/.zshenv";
  xdg.configFile =
    links.directories [ "atuin" "nvim" "nvim_deprecated" "ripgrep" "tmux" "yazi" ]
    // links.files [ "git" "zsh" ];

  home.packages = with pkgs; [
    # Shell and navigation
    atuin
    bat
    eza
    fd
    fzf
    neovim
    ranger
    ripgrep
    tmux
    tree-sitter
    yazi
    zoxide
    zsh-autosuggestions
    zsh-syntax-highlighting

    # Git and GitHub
    delta
    gh
    git
    git-lfs
    lazygit
  ];
}
