# Skills from other people's repos, pinned in flake.lock (`nix flake update`
# to update). Called from flake.nix with the flake inputs.
inputs:
let
  # Copy the skill folder to a store path named after its input, so `skills`
  # (config/zsh/functions.sh) can show where it came from.
  from =
    input: subdir:
    builtins.path {
      path = "${inputs.${input}}/${subdir}";
      name = input;
    };
in
{
  agentSkills.links = {
    grill-me = from "mattpocock-skills" "skills/productivity/grill-me";
    grilling = from "mattpocock-skills" "skills/productivity/grilling";
    tdd = from "mattpocock-skills" "skills/engineering/tdd";
    codebase-design = from "mattpocock-skills" "skills/engineering/codebase-design";
    show-me = from "humanlayer-skills" "plugins/show-me/skills/show-me";
    code-review = from "open-agents" ".agents/skills/code-review";
    thermo-nuclear-code-quality-review = from "cursor-plugins" "cursor-team-kit/skills/thermo-nuclear-code-quality-review";
  };
}
