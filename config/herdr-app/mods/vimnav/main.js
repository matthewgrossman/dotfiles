// Mounted as a 0px block in layouts/my-main.json. keys.json binds:
//
//   vimnav.left|down|up|right  Vim-aware ctrl-h/j/k/l: Vim in the focused pane gets
//                              the key (its own mapping hands off at a split edge),
//                              anything else moves focus to the neighbouring pane.
//   vimnav.copy-id             Copy the focused terminal's address (for `hc send`).
//
// Also watches `labels.vimnav` on the focused remote terminal so remote Neovim
// (which has `hc` but no `herdr-app`) can signal split edges back to this window.
import { View, div } from "gpui-kit";
import { checking, exec, focused, nextCommand, notify, panes, run, terminals } from "herdr";

// programs.json keys: vim/vi/view share "vim".
const VIM = new Set(["vim", "nvim"]);
const KEYS = { left: "ctrl-h", down: "ctrl-j", up: "ctrl-k", right: "ctrl-l" };

function navigate(direction) {
  const { pane, terminal } = focused() ?? {};
  const program = panes().find((p) => p.pane === pane)?.program?.key;
  if (terminal && VIM.has(program)) {
    run("terminal.send_key", { keys: KEYS[direction], terminal });
  } else {
    run("pane.go", { direction });
  }
}

async function copyId() {
  const terminal = focused()?.terminal;
  if (!terminal) return;
  await exec("sh", ["-c", 'printf "%s" "$1" | pbcopy', "sh", terminal]);
  notify({ title: `Copied ${terminal}`, level: "info", timeout: 2000 });
}

export default class VimNav extends View {
  init(_props, cx) {
    if (checking()) return;
    cx.spawn(async () => {
      for (;;) {
        const cmd = await nextCommand();
        if (cmd in KEYS) {
          navigate(cmd);
        } else if (cmd === "copy-id") {
          copyId().catch((e) => console.log(`vimnav.copy-id: ${e}`));
        }
      }
    });
  }

  syncRemoteEdge() {
    const terminal = focused()?.terminal;
    if (!terminal || !terminal.includes("/")) {
      this.remoteTerminal = null;
      this.remoteSeen = "";
      return;
    }
    const value = terminals().find((t) => t.address === terminal)?.labels?.vimnav ?? "";
    if (terminal !== this.remoteTerminal) {
      this.remoteTerminal = terminal;
      this.remoteSeen = value;
      return;
    }
    if (value && value !== this.remoteSeen) {
      this.remoteSeen = value;
      const direction = value.split(":")[0];
      if (direction in KEYS) {
        run("pane.go", { direction });
      }
    }
  }

  render() {
    if (!checking()) this.syncRemoteEdge();
    return div();
  }
}
