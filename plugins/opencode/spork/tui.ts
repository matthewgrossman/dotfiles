import { Plugin } from "@opencode/plugin/tui";
import { parseDestination, run, spork } from "./core.ts";
import { herdrApp } from "./herdr-app.ts";

const placement = herdrApp;

export default Plugin.define({
  id: "spork",
  setup(ctx) {
    return ctx.ui.slot({
      append: "app", // Command registration needs the mounted keymap provider.
      render() {
        ctx.keymap.layer(() => ({
          mode: "global",
          commands: [{
            id: "spork.fork", title: "Fork into a tab, worktree, or split", palette: true,
            slash: { name: "spork", arguments: true },
            async run(input) {
              try {
                const route = ctx.ui.router.current();
                if (route.type !== "session") throw new Error("Open a conversation first.");
                placement.check();
                let destination = parseDestination(placement, input);
                let title = "";
                let seed = "";
                if (!destination) {
                  destination = await ctx.ui.dialog.select({
                    title: "Open fork in",
                    current: placement.destinations[0].value,
                    options: placement.destinations.map(({ title, value }) => ({ title, value })),
                  });
                  if (destination == null) return;
                  const titlePrompt = placement.destinations.find((option) => option.value === destination)?.titlePrompt;
                  if (titlePrompt) {
                    const name = await ctx.ui.dialog.prompt({
                      title: titlePrompt,
                      placeholder: "Leave empty to keep the automatic label",
                    });
                    if (name == null) return;
                    title = name.trim();
                  }
                  const text = await ctx.ui.dialog.prompt({
                    title: "Seed prompt (optional)",
                    value: "You are now in a forked agent conversation.",
                  });
                  if (text == null) return;
                  seed = text.trim();
                }
                // The fork is launched as a separate `opencode` process, which connects to the default service.
                const connected = await ctx.client.server.info();
                const local = JSON.parse(await run("opencode", ["api", "get", "/api/info"]));
                if (connected.pid !== local.pid || connected.paths.tmp !== local.paths.tmp
                  || JSON.stringify(connected.urls) !== JSON.stringify(local.urls)) {
                  throw new Error("Use the default local OpenCode service.");
                }
                const sessionID = route.sessionID;
                if (ctx.data.session.status(sessionID) === "running") throw new Error("Wait for the session to finish.");
                if (!(await ctx.client.session.context({ sessionID })).length) throw new Error("Send a message before forking an empty conversation.");
                const source = await ctx.client.session.get({ sessionID });
                const { target } = await spork({ destination, seed, title }, {
                  sessionID,
                  cwd: source.location.directory,
                  fork: async () => (await ctx.client.session.fork({ sessionID })).id,
                  async move(fork, directory) {
                    await ctx.client.session.move({ sessionID: fork, directory });
                    await ctx.client.session.wait({ sessionID: fork });
                    const moved = await ctx.client.session.get({ sessionID: fork });
                    if (moved.location.directory !== directory) throw new Error("Fork did not move to the worktree; not starting OpenCode.");
                  },
                  async prompt(fork, text) { await ctx.client.session.prompt({ sessionID: fork, text }); },
                }, placement);
                ctx.ui.toast.show({ message: `Fork opened in ${target.id}`, variant: "success" });
              } catch (error) {
                ctx.ui.toast.show({ message: error instanceof Error ? error.message : String(error), variant: "error" });
              }
            },
          }],
        }));
        return null;
      },
    });
  },
});
