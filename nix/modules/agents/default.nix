{ config, lib, ... }:
let
  links = import ../../lib/links.nix { inherit config lib; };
  instructions = links.link "opencode/AGENTS.md";
in
{
  imports = [ ./external-tools.nix ./skills.nix ];

  externalTools = {
    opencode.enable = lib.mkDefault true;
    pi.enable = lib.mkDefault true;
    codex.enable = lib.mkDefault true;
  };

  home.file.".claude/CLAUDE.md".source = instructions;
  home.file.".codex/AGENTS.md".source = instructions;
  xdg.configFile = links.files [ "opencode" "pi" ] // {
    "pi/AGENTS.md".source = instructions;
  };
}
