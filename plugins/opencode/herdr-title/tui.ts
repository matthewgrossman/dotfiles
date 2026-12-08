import { execFile } from "node:child_process";
import { basename } from "node:path";
import { promisify } from "node:util";
import { Plugin } from "@opencode/plugin/tui";

const exec = promisify(execFile);
const run = async (command: string, args: string[]) => (await exec(command, args, { timeout: 5_000 })).stdout.trim();

/** The space and tab that hold this terminal, from the Herdr app's `herdr-app ls`. */
async function herdrPlace(terminal: string) {
  const { spaces } = JSON.parse(await run("herdr-app", ["ls"]));
  for (const space of spaces ?? []) {
    for (const tab of space.tabs ?? []) {
      if (tab.terminals?.some((t: { terminal: string }) => t.terminal === terminal)) return { space, tab };
    }
  }
  throw new Error(`terminal ${terminal} is not in the Herdr window`);
}

/** The repository's name, and the branch when `directory` is a linked worktree. */
async function gitPlace(directory: string) {
  const [top, common, branch] = (await run("git", [
    "-C", directory, "rev-parse", "--path-format=absolute", "--show-toplevel", "--git-common-dir", "--abbrev-ref", "HEAD",
  ])).split("\n");
  const main = common.endsWith("/.git") ? common.slice(0, -5) : common;
  return { repo: basename(main), linked: main !== top, branch };
}

export default Plugin.define({
  id: "herdr-title",
  setup(ctx) {
    const terminal = process.env.HC_TERMINAL_ID;
    if (!terminal) return;
    const handled = new Set<string>();
    let disposed = false;

    async function nameCurrentSession() {
      const route = ctx.ui.router.current();
      if (route.type !== "session" || handled.has(route.sessionID)) return;
      const session = ctx.data.session.get(route.sessionID);
      // Wait for OpenCode's initial title so an in-flight AI title cannot
      // overwrite ours. Only touch sessions created since this client started.
      if (!session || session.time.created < performance.timeOrigin || session.parentID || session.fork || !session.title) return;
      handled.add(route.sessionID);
      try {
        const directory = session.location?.directory ?? process.cwd();
        const [{ space, tab }, git] = await Promise.all([
          herdrPlace(terminal),
          gitPlace(directory).catch(() => undefined),
        ]);
        const project = git?.repo ?? space.name ?? basename(directory);
        const worktree = git?.linked ? space.name || git.branch : "main";
        const title = [project, worktree, tab.name].map((part: string) => String(part).trim().replace(/[\r\n\t]/g, " ")).join(":");
        if (!disposed) await ctx.client.session.update({ sessionID: route.sessionID, title });
      } catch (error) {
        if (!disposed) ctx.ui.toast.show({ message: `Herdr session naming failed: ${error}`, variant: "error" });
      }
    }

    // Routes/cache hydrate asynchronously; also handles /new without subscribing
    // to creation events from unrelated clients on the shared server.
    const timer = setInterval(() => void nameCurrentSession(), 250);
    void nameCurrentSession();
    return () => { disposed = true; clearInterval(timer); };
  },
});
