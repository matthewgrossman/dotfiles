# Each feature owns its config paths. Link writable directories file by file
# so applications can create their own state next to the tracked files.
{ config, lib }:
let
  root = ../../config;
  link = path: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/config/${path}";
  directories = paths: lib.genAttrs paths (path: { source = link path; });
in
{
  inherit link directories;
  files = dirs: directories (lib.concatMap (dir:
    map (file: lib.removePrefix "${toString root}/" (toString file))
      (lib.filesystem.listFilesRecursive (root + "/${dir}"))
  ) dirs);
}
