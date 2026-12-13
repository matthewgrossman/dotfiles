{
  config,
  lib,
  pkgs,
  ...
}:
{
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
}
