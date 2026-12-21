// Cmd-click a .md path in a terminal: open it rendered beside that terminal,
// with notes going to the terminal's agent.
import { run } from "herdr";

export function handleLink({ link, source }) {
  if (link.kind !== "file" || !link.path || source.machine) return "pass";
  run("pane.split", {
    direction: "right",
    pane: source.pane,
    mod: "md-review",
    props: { file: link.path, terminal: source.terminal, tab: source.tab },
  });
  return "handled";
}
