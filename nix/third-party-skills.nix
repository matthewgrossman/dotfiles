# Skills from other people's repos, pinned in flake.lock (`nix flake update`
# to update). Called from flake.nix with the flake inputs.
inputs: {
  agentSkills.links = {
    grill-me = "${inputs.mattpocock-skills}/skills/productivity/grill-me";
    grilling = "${inputs.mattpocock-skills}/skills/productivity/grilling";
    tdd = "${inputs.mattpocock-skills}/skills/engineering/tdd";
    codebase-design = "${inputs.mattpocock-skills}/skills/engineering/codebase-design";
    show-me = "${inputs.humanlayer-skills}/plugins/show-me/skills/show-me";
    code-review = "${inputs.open-agents}/.agents/skills/code-review";
    thermo-nuclear-code-quality-review = "${inputs.cursor-plugins}/cursor-team-kit/skills/thermo-nuclear-code-quality-review";
  };
}
