{ dotfiles, ... }:
{
  imports = [
    dotfiles.homeManagerModules.linux
    dotfiles.homeManagerModules.common
  ];

  home.username = "mg";
}
