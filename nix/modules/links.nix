let
  root = ../../config;
  base = [ "git" "nvim" "ripgrep" "tmux" "zsh" ];
  # Keep these directories writable for app state. Link only tracked files.
  perFile = [ "git" "herdr-app" "opencode" "pi" "zed" "zsh" ];

  link = config: path:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/config/${path}";

  linksFor = config: lib: names:
    let
      paths = lib.concatMap (name:
        if builtins.elem name perFile then
          map (file: lib.removePrefix "${toString root}/" (toString file))
            (lib.filesystem.listFilesRecursive (root + "/${name}"))
        else
          [ name ]
      ) names;
    in
    lib.genAttrs paths (path: { source = link config path; });
in
{
  common = { config, lib, ... }: {
    home.file.".zshenv".source = link config "zsh/.zshenv";
    xdg.configFile = linksFor config lib base;
  };

  development = { config, lib, pkgs, ... }:
    let
      excluded = base ++ lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) "hammerspoon";
      extras = builtins.attrNames (builtins.removeAttrs (builtins.readDir root) excluded);
      instructions = link config "opencode/AGENTS.md";
    in
    {
      home.file.".claude/CLAUDE.md".source = instructions;
      home.file.".codex/AGENTS.md".source = instructions;
      xdg.configFile = linksFor config lib extras // {
        "pi/AGENTS.md".source = instructions;
      };
    };
}
