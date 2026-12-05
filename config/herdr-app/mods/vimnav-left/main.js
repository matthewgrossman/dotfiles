// One file behind every vimnav-* mod (the others symlink here): keys.json binds
// a key to `mod.open:vimnav-<action>`, which opens that mod as an invisible
// overlay on any layout, the shipped `main` included. It reads its action from
// its own name, acts on the focused terminal, and closes itself.
//
//   vimnav-left|down|up|right  Vim-aware ctrl-h/j/k/l: Vim in the focused pane gets
//                              the key (its own mapping hands off at a split edge),
//                              anything else moves focus to the neighbouring pane.
//   vimnav-copy-id             Copy the focused terminal's address (for `hc send`).
//
// A mod's imports must resolve inside its own folder, so the folders can't share
// a helper module: this stays one self-contained file.
import { View, div } from "gpui-kit";
import { checking, closeOverlay, exec, focused, notify, panes, props, run } from "herdr";

// programs.json keys: vim/vi/view share "vim".
const VIM = new Set(["vim", "nvim"]);
const KEYS = { left: "ctrl-h", down: "ctrl-j", up: "ctrl-k", right: "ctrl-l" };

// Navigation stays synchronous: `mod.open` toggles, so a second press while this
// overlay is still open would close it mid-await and drop both presses. The
// program the app reports trails starting or quitting Vim by about half a second.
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
  init() {
    if (checking()) return;
    const overlay = props().overlay; // "mod-vimnav-<action>"
    const action = overlay.replace(/^mod-vimnav-/, "");
    if (action in KEYS) {
      navigate(action);
      closeOverlay(overlay);
    } else if (action === "copy-id") {
      // A closed overlay's pending async calls never resume, so close when done.
      copyId()
        .catch((e) => console.log(`vimnav-copy-id: ${e}`))
        .finally(() => closeOverlay(overlay));
    } else {
      closeOverlay(overlay);
    }
  }

  render() {
    return div();
  }
}
