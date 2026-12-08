import { randomUUID } from "node:crypto";
import { execFile } from "node:child_process";
import { readFile, stat } from "node:fs/promises";
import { homedir } from "node:os";
import { basename, join, relative } from "node:path";
import { promisify } from "node:util";
import { run, type Placement, type Target } from "./core.ts";

const exec = promisify(execFile);

/** `herdr-app do` prints `{"error": "..."}` on stdout and exits 1. */
function herdrFailure(error: unknown): string | undefined {
  if (!error || typeof error !== "object" || !("stdout" in error) || typeof error.stdout !== "string") return;
  try {
    const failure = JSON.parse(error.stdout).error;
    if (typeof failure === "string") return failure;
  } catch { /* Non-Herdr failures retain their original message. */ }
}

const herdr = async (command: string, args: Record<string, unknown>) =>
  JSON.parse(await run("herdr-app", ["do", command, JSON.stringify(args)]));

/** This terminal's space, tab and pane in the Herdr window. */
async function here() {
  const terminal = process.env.HC_TERMINAL_ID!;
  const { spaces } = JSON.parse(await run("herdr-app", ["ls"]));
  for (const space of spaces ?? []) {
    for (const tab of space.tabs ?? []) {
      const found = tab.terminals?.find((t: { terminal: string }) => t.terminal === terminal);
      if (found) return { terminal, space: space.id as string, tab: tab.id as string, pane: found.pane as string };
    }
  }
  throw new Error(`Terminal ${terminal} is not in the Herdr window.`);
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

/** Where Herdr's New worktree dialog puts checkouts: settings.json `worktrees.directory`. */
export async function worktreesDirectory(): Promise<string> {
  const home = homedir();
  const settings = join(process.env.HERDR_APP_HOME || join(home, ".config", "herdr-app"), "settings.json");
  const directory = await readFile(settings, "utf8")
    .then((text) => JSON.parse(text)?.worktrees?.directory, () => undefined);
  const path = typeof directory === "string" && directory ? directory : "~/.herdr/worktrees";
  return path === "~" ? home : path.startsWith("~/") ? join(home, path.slice(2)) : path;
}

/** Herdr's folder name for a branch: anything but letters, digits, `.`, `_` and `-` becomes `-`. */
export const slug = (branch: string) =>
  branch.normalize("NFC").replace(/[^\p{L}\p{M}\p{N}._-]+/gu, "-").replace(/^-+|-+$/g, "");

/** Placement for the Herdr desktop app (`herdr-app do`, terminals from herdr-core). */
export const herdrApp: Placement = {
  name: "herdr-app",
  destinations: [
    { title: "New tab", value: "tab", titlePrompt: "Tab title (optional)" },
    { title: "Worktree", value: "worktree", titlePrompt: "Worktree space title (optional)" },
    { title: "Right", value: "right" },
    { title: "Below", value: "down" },
  ],

  check() {
    if (!process.env.HC_TERMINAL_ID) throw new Error("The Herdr app is required for now.");
  },

  source: () => ({ terminal: process.env.HC_TERMINAL_ID }),

  // Tabs and splits start OpenCode as their own command, so creating them waits
  // for launch(). A worktree is made here, before the fork exists.
  async create(destination, { cwd, title }, target) {
    target.name = `spork-${randomUUID().slice(0, 8)}`;
    target.details.destination = destination;
    target.details.title = title;
    Object.assign(target.details, await here());
    if (destination !== "worktree") return;
    const root = (await run("git", ["-C", cwd, "rev-parse", "--show-toplevel"])).trim();
    const common = (await run("git", ["-C", cwd, "rev-parse", "--path-format=absolute", "--git-common-dir"])).trim();
    const main = common.endsWith("/.git") ? common.slice(0, -5) : common;
    const base = await defaultBranch(root);
    const branch = `spork/${target.name.slice(6)}`;
    const path = join(await worktreesDirectory(), basename(main), slug(branch));
    await run("git", ["-C", root, "worktree", "add", "-b", branch, path, base]);
    target.details.worktree = path;
    target.recovery.push(`Kept worktree ${path} (branch ${branch}).`);
    target.cwd = join(path, relative(root, cwd));
    if (!(await stat(target.cwd).catch(() => undefined))?.isDirectory()) {
      throw new Error(`The conversation's subdirectory does not exist on the default branch (${base}).`);
    }
  },

  async launch(target, args) {
    const argv = ["opencode", ...args];
    const { destination, title, space, pane, worktree } = target.details as Record<string, string>;
    const created = destination === "worktree"
      ? await herdr("space.new", { folder: worktree, argv, ...(title ? { name: title } : {}) })
      : destination === "tab"
        ? await herdr("tab.new", { space, folder: target.cwd, argv, ...(title ? { name: title } : {}) })
        // Unlike tabs and spaces, splits run argv directly, without the login
        // shell's environment (OpenCode then fails), so start a login shell too.
        : await herdr("pane.split", { direction: destination, pane, argv: ["/bin/zsh", "-lic", '"$@"; exec "$0" -li', "/bin/zsh", ...argv] });
    target.details.created = created;
    target.id = created.terminal;
    if (target.id) target.recovery.push(`Opened terminal ${target.id}.`);
  },

  describeError(error) {
    const failure = herdrFailure(error);
    return failure ? { code: "herdr", message: failure } : undefined;
  },

  // Bounded independently so diagnosis can't hang recovery.
  snapshot: (target: Target) => exec("hc", ["get", "--json", target.id!], { timeout: 2_000 })
    .then(({ stdout }) => JSON.parse(stdout), (error) => ({ error: String(error) }))
    .catch((error) => ({ error: String(error) })),

  async notify(title, body) {
    await run("osascript", ["-e", "on run argv", "-e", "display notification (item 2 of argv) with title (item 1 of argv)", "-e", "end run", title, body]);
  },
};
