{ dotfiles, ... }:
{
  imports = [
    dotfiles.homeManagerModules.linux
    dotfiles.homeManagerModules.common
    dotfiles.homeManagerModules.shell
    dotfiles.homeManagerModules.development
    dotfiles.homeManagerModules.operations
    dotfiles.homeManagerModules.linuxTerminals
    dotfiles.homeManagerModules.agents
  ];

  home.username = "mg";
}
