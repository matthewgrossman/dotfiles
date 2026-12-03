import { randomUUID } from "node:crypto";
import { execFile } from "node:child_process";
import { stat } from "node:fs/promises";
import { join, relative } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { promisify } from "node:util";
import { run, type Placement, type Target } from "./core.ts";

const exec = promisify(execFile);

function herdrFailure(error: unknown): { code: string; message: string } | undefined {
  if (!error || typeof error !== "object" || !("stderr" in error) || typeof error.stderr !== "string") return;
  try {
    const failure = JSON.parse(error.stderr).error;
    if (typeof failure?.code === "string" && typeof failure.message === "string") return failure;
  } catch { /* Non-Herdr failures retain their original message. */ }
}

export async function defaultBranch(root: string): Promise<string> {
  const heads = (await run("git", ["-C", root, "for-each-ref", "--format=%(refname) %(symref)", "refs/remotes"]))
    .trim().split("\n").map((line) => line.split(" "))
    .filter(([ref, target]) => ref.endsWith("/HEAD") && target);
  const remote = heads.find(([ref]) => ref === "refs/remotes/origin/HEAD") ?? (heads.length === 1 ? heads[0] : undefined);
  if (!remote && heads.length > 1) throw new Error("Remote default branches are ambiguous. Set origin/HEAD before creating a worktree.");
  const exists = async (ref: string) => run("git", ["-C", root, "rev-parse", "--verify", `${ref}^{commit}`]).then(() => true, () => false);
  if (remote) {
    const local = remote[1].replace(/^refs\/remotes\/[^/]+\//, "refs/heads/");
    if (await exists(local)) return local;
    if (await exists(remote[1])) return remote[1];
    throw new Error("The repository's recorded default branch is unavailable locally.");
  }
  for (const name of ["main", "master"]) {
    const ref = `refs/heads/${name}`;
    if (await exists(ref)) return ref;
  }
  throw new Error("Cannot determine the default branch. Set a remote HEAD or create a local main/master branch.");
}

/** Placement for the Herdr terminal multiplexer's `herdr` CLI (not the newer `hc`). */
export const herdrTui: Placement = {
  name: "herdr-tui",
  destinations: [
    { title: "New tab", value: "tab", titlePrompt: "Tab title (optional)" },
    { title: "Worktree", value: "worktree", titlePrompt: "Worktree workspace title (optional)" },
    { title: "Right", value: "right" },
    { title: "Below", value: "down" },
  ],

  check() {
    if (process.env.HERDR_ENV !== "1" || !process.env.HERDR_PANE_ID) throw new Error("Herdr is required for now.");
  },

  source: () => ({
    pane: process.env.HERDR_PANE_ID,
    workspace: process.env.HERDR_WORKSPACE_ID,
    tab: process.env.HERDR_TAB_ID,
  }),

  async create(destination, { cwd, title }, target) {
    const caller = process.env.HERDR_PANE_ID!;
    const workspace = process.env.HERDR_WORKSPACE_ID;
    if (destination === "tab" && !workspace) throw new Error("Herdr workspace context is missing.");
    target.name = `spork-${randomUUID().slice(0, 8)}`;
    let created;
    if (destination === "worktree") {
      const root = (await run("git", ["-C", cwd, "rev-parse", "--show-toplevel"])).trim();
      // Git lists the main checkout first; -z preserves paths without quoting.
      // Herdr rejects creation from a linked checkout, even though Git allows it.
      const first = (await run("git", ["-C", root, "worktree", "list", "--porcelain", "-z"])).split("\0")[0];
      if (!first.startsWith("worktree ")) throw new Error("Cannot determine the repository's parent checkout.");
      const parent = first.slice("worktree ".length);
      const base = await defaultBranch(root);
      created = JSON.parse(await run("herdr", [
        "worktree", "create", "--cwd", parent, "--branch", `spork/${target.name.slice(6)}`,
        "--base", base, "--focus",
        ...(title ? ["--label", title] : []),
      ]));
      target.details.workspace = created.result?.workspace?.workspace_id;
      target.recovery.push(`Kept workspace ${created.result?.workspace?.workspace_id ?? "(inspect Herdr)"}.`);
      const path = created.result?.worktree?.path;
      if (!path) throw new Error("No worktree path returned; inspect Herdr before retrying.");
      target.recovery.push(`Worktree: ${path}.`);
      target.cwd = join(path, relative(root, cwd));
      if (!(await stat(target.cwd).catch(() => undefined))?.isDirectory()) {
        throw new Error(`The conversation's subdirectory does not exist on the default branch (${base}).`);
      }
    } else created = JSON.parse(await run("herdr", destination === "tab"
      ? ["tab", "create", "--workspace", workspace!, "--cwd", cwd, "--focus", ...(title ? ["--label", title] : [])]
      : ["pane", "split", "--pane", caller, "--direction", destination, "--cwd", cwd, "--focus"]));
    target.details.workspace ??= created.result?.tab?.workspace_id ?? created.result?.pane?.workspace_id ?? created.result?.root_pane?.workspace_id ?? workspace;
    target.details.tab = created.result?.tab?.tab_id ?? created.result?.pane?.tab_id ?? created.result?.root_pane?.tab_id;
    target.id = (created.result?.root_pane ?? created.result?.pane)?.pane_id;
    if (!target.id) throw new Error("No pane ID returned; inspect Herdr before retrying.");
    target.recovery.push(`Kept pane ${target.id}.`);
  },

  async launch(target, args) {
    const attempts: { time: string; code?: string; message: string }[] = [];
    target.details.launchAttempts = attempts;
    for (let attempt = 0; ; attempt++) {
      try {
        await run("herdr", ["agent", "start", target.name!, "--kind", "opencode", "--pane", target.id!, "--", ...args]);
        return;
      } catch (error) {
        const failure = herdrFailure(error);
        attempts.push({ time: new Date().toISOString(), code: failure?.code, message: failure?.message ?? String(error) });
        // A fresh shell may still be initializing. Only retry an explicit
        // pre-launch rejection; timeouts/input failures may have launched it.
        if (failure?.code !== "agent_pane_busy" || attempt >= 10) throw error;
        await delay(300);
      }
    }
  },

  describeError(error) {
    const failure = herdrFailure(error);
    return failure && { code: failure.code, message: `${failure.code}: ${failure.message}` };
  },

  // Bounded independently so diagnosis can't hang recovery.
  snapshot: (target: Target) => exec("herdr", ["pane", "process-info", "--pane", target.id!], { timeout: 2_000 })
    .then(({ stdout }) => JSON.parse(stdout), (error) => ({ error: String(error) }))
    .catch((error) => ({ error: String(error) })),

  async notify(title, body) {
    await run("herdr", ["notification", "show", title, "--body", body]);
  },
};
