{
  config,
  lib,
  pkgs,
  ...
}:
let
  configRoot = ../../config;
  dotfilesConfigDir = "${config.home.homeDirectory}/dotfiles/config";
  mkLink = relPath: config.lib.file.mkOutOfStoreSymlink "${dotfilesConfigDir}/${relPath}";

  # These applications write generated data alongside their configuration, so
  # keep their destination directories real and link only tracked files.
  fileLinkDirs = [
    "git"
    "herdr-app"
    "opencode"
    "pi"
    "zed"
    "zsh"
  ];

  topLevelEntries = builtins.removeAttrs (builtins.readDir configRoot)
    (lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) "hammerspoon");

  dirLinks = lib.concatMapAttrs (
    name: type:
    if type == "directory" && !(builtins.elem name fileLinkDirs) then
      { ${name}.source = mkLink name; }
    else
      { }
  ) topLevelEntries;

  topLevelFileLinks = lib.concatMapAttrs (
    name: type:
    if type != "directory" then
      { ${name}.source = mkLink name; }
    else
      { }
  ) topLevelEntries;

  perFileLinks = builtins.listToAttrs (
    lib.concatMap (
      dir:
      if builtins.hasAttr dir topLevelEntries then
        map (
          file:
          let
            relPath = lib.removePrefix "${toString configRoot}/" (toString file);
          in
          lib.nameValuePair relPath { source = mkLink relPath; }
        ) (lib.filesystem.listFilesRecursive (configRoot + "/${dir}"))
      else
        [ ]
    ) fileLinkDirs
  );
in
{
  # zsh doesn't follow XDG standards
  home.file.".zshenv".source = mkLink "zsh/.zshenv";

  # One set of global agent instructions for every agent.
  home.file.".claude/CLAUDE.md".source = mkLink "opencode/AGENTS.md";
  home.file.".codex/AGENTS.md".source = mkLink "opencode/AGENTS.md";

  xdg.configFile = dirLinks // topLevelFileLinks // perFileLinks // {
    "pi/AGENTS.md".source = mkLink "opencode/AGENTS.md";
  };
}
