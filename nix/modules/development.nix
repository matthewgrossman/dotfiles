{ config, lib, pkgs, ... }:
let
  links = import ../lib/links.nix { inherit config lib; };
in
{
  xdg.configFile = links.directories [ "ty" "worktrunk" ] // links.files [ "zed" ];

  home.packages =
    with pkgs;
    [
      go
      nodejs
      python3
      ruff
      rustup
      shellcheck
      uv
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      bun
      fswatch
      git-filter-repo
      glab
      graphviz
      imagemagick
      lua-language-server
      mise
      mkcert
      ninja
      pandoc
      ty
      universal-ctags
      yarn
    ];
}
