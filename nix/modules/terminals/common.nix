{ config, lib, ... }:
let
  links = import ../../lib/links.nix { inherit config lib; };
in
{
  xdg.configFile =
    links.directories [ "ghostty" "kitty" "rex" "wezterm" ]
    // links.files [ "herdr-app" ];
}
