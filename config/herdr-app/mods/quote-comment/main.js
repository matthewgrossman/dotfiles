// Comment on highlighted text: keys.json binds cmd-e to
// `mod.open:quote-comment`. Highlight text in a terminal, press the keys, type a
// comment; Enter pastes the text as a `>` quote with the comment under it into
// that terminal without submitting, so several can pile up. Shift+Enter starts a
// new line, Esc cancels.
//
// The highlighted text comes from the clipboard: Herdr (`copy_on_select`) and
// OpenCode both copy on select, and only OpenCode knows its own selection.
// OpenCode shows the paste in full because cli.json sets `prompt.paste: full`.
import { View, div } from "gpui-kit";
import { v_flex, TextareaState, Textarea } from "gpui-base";
import { checking, closeOverlay, exec, focused, notify, props, run, theme } from "herdr";

const PREVIEW_LINES = 8;

// Mods get a minimal environment; without a UTF-8 locale pbcopy/pbpaste mangle non-ASCII.
const sh = (script, ...args) => exec("/bin/sh", ["-c", `export LC_ALL=en_US.UTF-8; ${script}`, "sh", ...args]);
const setClipboard = (text) => sh('printf "%s" "$1" | /usr/bin/pbcopy', text);

// The text without trailing spaces, blank edges or the indent every line shares.
function tidy(text) {
  const lines = text.replace(/\r\n?/g, "\n").split("\n").map((l) => l.trimEnd());
  while (lines.length && !lines[0]) lines.shift();
  while (lines.length && !lines.at(-1)) lines.pop();
  const indent = Math.min(...lines.filter(Boolean).map((l) => l.length - l.trimStart().length));
  return lines.map((l) => l.slice(indent));
}

export default class QuoteComment extends View {
  init(_props, cx) {
    this.terminal = focused()?.terminal ?? null;
    this.lines = null; // null until the clipboard is read
    this.input = TextareaState.new({ placeholder: "Comment…" });
    this.input.set_auto_grow(1, 12);
    this.input.on("submit", (e, cx) => {
      if (e.shift) return;
      // A textarea has already typed Enter's newline at the cursor: take it out.
      const { start } = this.input.selected_range();
      this.input.set_selected_range({ start: start - 1, end: start });
      this.input.replace("");
      cx.spawn(() => this.insert());
    });
    this.input.focus();
    cx.timer.after(600, () => this.input.focus());
    this.handle = cx.focus_handle();
    if (checking()) return;
    cx.spawn(async (cx) => {
      this.lines = tidy((await sh("/usr/bin/pbpaste")).stdout);
      cx.notify();
    });
  }

  dismiss() {
    closeOverlay(props().overlay);
  }

  async insert() {
    const comment = this.input.value().trim();
    if (!this.lines?.length || !comment || this.sent) return;
    if (!this.terminal) return notify({ title: "No terminal to paste into", level: "error" });
    this.sent = true;
    const quote = this.lines.map((l) => `> ${l}`.trimEnd()).join("\n");
    await setClipboard(`${quote}\n\n${comment}\n\n`);
    // terminal.paste goes to whatever has the keyboard, so give it back first.
    this.dismiss();
    run("pane.focus", { terminal: this.terminal });
    run("terminal.paste");
  }

  render() {
    const t = theme();
    const lines = this.lines ?? [];
    const more = lines.length - PREVIEW_LINES;
    return v_flex()
      .id("quote-comment")
      .track_focus(this.handle)
      .w_full().min_h(0).p(18).gap(10)
      .bg(t.popover).text_size(13)
      .on_key_down((e, cx) => {
        if (e.key !== "escape") return;
        this.dismiss();
        cx.stop_propagation();
      })
      .child(v_flex().pl(10).border_l_2().border_color(t.input).text_color(t.dim)
        .children(lines.slice(0, PREVIEW_LINES).map((l) => div().truncate().child(l || " ")))
        .when(more > 0, (el) => el.child(`… ${more} more line${more === 1 ? "" : "s"}`))
        .when(this.lines?.length === 0, (el) => el.child("Nothing copied: highlight some text first")))
      .child(div().w_full().flex_none().px(10).py(8).rounded(9).border_1().border_color(t.accent).bg(t.background)
        .child(Textarea.new(this.input).w_full().text_size(12.8).text_color(t.foreground)))
      .child(div().text_size(11).text_color(t.dim).child("Enter adds it to the prompt, unsent · ⇧Enter new line · Esc"));
  }
}
