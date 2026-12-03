import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { appendFile, mkdir } from "node:fs/promises";
import { homedir } from "node:os";
import { dirname, join } from "node:path";

const exec = promisify(execFile);
export const run = async (command: string, args: string[]) => (await exec(command, args, { timeout: 45_000 })).stdout;

export type Destination = { title: string; value: string; titlePrompt?: string };
export type SporkOptions = { destination: string; seed: string; title?: string };

/** Where a fork is opened. Filled in by the placement as it creates resources, so failures can report partial progress. */
export type Target = {
  cwd: string;
  id?: string;
  name?: string;
  recovery: string[];
  details: Record<string, unknown>;
};

/** Opens a fork somewhere OpenCode can run: a multiplexer pane, tab, or worktree. */
export interface Placement {
  name: string;
  destinations: readonly Destination[];
  /** Throws when this placement can't be used from the current environment. */
  check(): void;
  source(): Record<string, unknown>;
  create(destination: string, options: { cwd: string; title: string }, target: Target): Promise<void>;
  launch(target: Target, args: string[]): Promise<void>;
  describeError?(error: unknown): { code: string; message: string } | undefined;
  snapshot?(target: Target): Promise<unknown>;
  notify?(title: string, body: string): Promise<void>;
}

/** The OpenCode conversation being forked. */
export interface Conversation {
  sessionID: string;
  cwd: string;
  fork(): Promise<string>;
  move(fork: string, directory: string): Promise<void>;
  prompt(fork: string, text: string): Promise<void>;
}

export function parseDestination(placement: Placement, input?: string): string | undefined {
  const value = input?.trim();
  if (!value) return;
  if (!placement.destinations.some((option) => option.value === value)) {
    throw new Error(`Usage: /spork [${placement.destinations.map((option) => option.value).join("|")}]`);
  }
  return value;
}

/** Own launch ordering and failure recovery; the placement owns topology. */
export async function spork(options: SporkOptions, conversation: Conversation, placement: Placement) {
  let stage = "Creating destination";
  let fork: string | undefined;
  const target: Target = { cwd: conversation.cwd, recovery: [], details: {} };
  const startedAt = new Date().toISOString();
  try {
    placement.check();
    await placement.create(options.destination, { cwd: conversation.cwd, title: options.title?.trim() ?? "" }, target);
    stage = "Forking conversation";
    fork = await conversation.fork();
    target.recovery.push(`Fork: ${fork}.`);
    stage = "Preparing fork";
    if (target.cwd !== conversation.cwd) await conversation.move(fork, target.cwd);
    stage = "Starting fork";
    await placement.launch(target, [target.cwd, "--session", fork]);
    if (options.seed.trim()) {
      stage = "Sending seed (do not automatically retry if delivery is uncertain)";
      await conversation.prompt(fork, options.seed);
    }
    return { target, fork };
  } catch (error) {
    const redact = (text: unknown) => {
      if (typeof text !== "string" || !options.seed) return text;
      return text.replaceAll(options.seed, "[seed redacted]")
        .replaceAll(JSON.stringify(options.seed).slice(1, -1), "[seed redacted]");
    };
    const described = placement.describeError?.(error);
    const reason = redact(described?.message ?? (error instanceof Error ? error.message : String(error)));
    const recovery = target.recovery.join(" ");
    let message = `${stage}: ${reason} ${recovery}`.trim();
    const logPath = join(process.env.XDG_STATE_HOME || join(homedir(), ".local", "state"), "spork", "failures.jsonl");
    let logStatus = `Failure log: ${logPath}`;
    const processInfo = target.id ? await placement.snapshot?.(target) : undefined;
    const details = error instanceof Error ? error as Error & { code?: string | number; signal?: string; killed?: boolean; stdout?: string; stderr?: string } : undefined;
    const scrub = (value: unknown) => value === undefined ? undefined : JSON.parse(JSON.stringify(value, (_key, item) => redact(item)));
    try {
      await mkdir(dirname(logPath), { recursive: true, mode: 0o700 });
      await appendFile(logPath, JSON.stringify({
        time: new Date().toISOString(), startedAt, stage, placement: placement.name,
        destination: options.destination, source: conversation.sessionID, sourceCwd: conversation.cwd,
        sourcePlacement: placement.source(), target: target.id, targetName: target.name, targetDetails: scrub(target.details),
        fork, cwd: target.cwd, seedProvided: Boolean(options.seed.trim()),
        error: { name: details?.name, code: described?.code ?? details?.code, message: reason,
          stdout: redact(details?.stdout), stderr: redact(details?.stderr), stack: redact(details?.stack),
          signal: details?.signal, killed: details?.killed },
        processInfo: scrub(processInfo),
      }) + "\n", { mode: 0o600 });
    } catch (logError) {
      logStatus = `Could not write failure log ${logPath}: ${logError instanceof Error ? logError.message : logError}`;
    }
    message += ` ${logStatus}.`;
    // Destination creation changes focus, so a source-only toast is easy to miss.
    if (recovery) await placement.notify?.("Spork failed", `${logStatus}. ${stage}: ${reason}`).catch(() => {});
    throw new Error(message, { cause: error });
  }
}
