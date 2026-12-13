{ config, pkgs, ... }:
{
  homebrew.enable = true;
  homebrew.casks = [
    "herdr-app"
    "rex-app"
    "ghostty"
  ];
  home-manager.users.${config.system.primaryUser} = {
    imports = [ ./common.nix ];
    home.packages = [ pkgs.zellij ];
  };
}
