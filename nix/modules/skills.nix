# Agent skills, linked into ~/.agents/skills (OpenCode, Codex, Pi) and
# ~/.claude/skills (Claude Code). Skills in a checkout's skills/ folder link to
# the checkout, so edits apply without `renix`; adding or removing one needs
# `git add` and `renix`. Third-party skills use the inputs pinned by dotfiles.
{
  config,
  dotfiles,
  lib,
  ...
}:
let
  cfg = config.agentSkills;
  home = config.home.homeDirectory;
  inputs = dotfiles.inputs;

  # One link per skill folder in `source`, pointing at the same folder under
  # `checkout` so the link follows the working tree.
  localSkills =
    { source, checkout }:
    lib.mapAttrs (name: _: config.lib.file.mkOutOfStoreSymlink "${checkout}/${name}") (
      lib.filterAttrs (_: type: type == "directory") (builtins.readDir source)
    );
in
{
  options.agentSkills = {
    links = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = "Skill name to skill folder.";
    };
    localDirs = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            source = lib.mkOption {
              type = lib.types.path;
              description = "The skills/ folder in the flake, read to list the skills.";
            };
            checkout = lib.mkOption {
              type = lib.types.str;
              description = "The same folder in the local checkout, which the links point at.";
            };
          };
        }
      );
      default = [ ];
    };
  };

  config = lib.mkIf config.dotfiles.development {
    agentSkills.localDirs = [
      {
        source = ../../skills;
        checkout = "${home}/dotfiles/skills";
      }
    ];
    agentSkills.links = lib.mkMerge ([
      {
        grill-me = "${inputs.mattpocock-skills}/skills/productivity/grill-me";
        grilling = "${inputs.mattpocock-skills}/skills/productivity/grilling";
        tdd = "${inputs.mattpocock-skills}/skills/engineering/tdd";
        codebase-design = "${inputs.mattpocock-skills}/skills/engineering/codebase-design";
        show-me = "${inputs.humanlayer-skills}/plugins/show-me/skills/show-me";
        code-review = "${inputs.open-agents}/.agents/skills/code-review";
        thermo-nuclear-code-quality-review = "${inputs.cursor-plugins}/cursor-team-kit/skills/thermo-nuclear-code-quality-review";
      }
    ] ++ map localSkills cfg.localDirs);

    home.file = lib.concatMapAttrs (name: source: {
      ".agents/skills/${name}".source = source;
      ".claude/skills/${name}".source = source;
    }) cfg.links;
  };
}
