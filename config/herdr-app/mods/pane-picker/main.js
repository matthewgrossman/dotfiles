// Insert a reference to another terminal: keys.json binds ctrl-/ f to
// `mod.open:pane-picker`. Type to filter (every word must appear in the space,
// tab, title, folder, program or address), ↑/↓ to move, Enter types `hc <address>`
// into the terminal that opened the picker without submitting it, ctrl+y copies
// it instead, ctrl+t switches between agents and every terminal, Esc closes.
// Rows start with the agents near the one that opened it: its parent and helpers,
// then the current tab, the current space and the same git repo (worktrees
// included), each tagged with why; then the rest.
import { View, div } from "gpui-kit";
import { v_flex, h_flex, InputState, Input } from "gpui-base";
import { closeOverlay, exec, focused, notify, panes, props, run, spaces, terminals, theme } from "herdr";

const ROW = 32;
const MAX_ROWS = 14;
const NEAR = ["parent", "helper", "this tab", "this space", "same repo"];

// A folder's repo (its shared .git, so worktrees match), or null. Mods get a minimal PATH.
const repos = new Map();
function repoOf(cwd) {
  if (!repos.has(cwd)) repos.set(cwd, exec("/bin/sh", ["-c",
    'PATH="$HOME/.nix-profile/bin:/etc/profiles/per-user/$USER/bin:/usr/bin:$PATH" exec git -C "$1" rev-parse --path-format=absolute --git-common-dir',
    "sh", cwd], { timeout: 5000 }).then((r) => r.code === 0 ? r.stdout.trim() || null : null, () => null));
  return repos.get(cwd);
}

export default class PanePicker extends View {
  init(_props, cx) {
    this.source = focused()?.terminal ?? null;
    this.all = false;
    this.filter = "";
    this.at = 0;
    this.scroll = 0;
    this.input = InputState.new({ placeholder: "Filter by space, tab, title, folder, program or address…" });
    this.input.on("change", (_e, cx) => {
      this.filter = this.input.value();
      this.at = 0;
      cx.notify();
    });
    this.input.on("submit", () => this.pick(this.rows()[this.at], false));
    this.input.focus();
    cx.timer.after(600, () => this.input.focus());
    this.repo = {}; // cwd -> repo, filled in as git answers
    for (const cwd of new Set(panes().map((p) => p.cwd).filter(Boolean))) {
      repoOf(cwd).then((repo) => {
        this.repo[cwd] = repo;
        cx.notify();
      });
    }
    this.handle = cx.focus_handle();
  }

  close() {
    closeOverlay(props().overlay);
  }

  rows() {
    const here = focused();
    const where = new Map();
    for (const space of spaces()) for (const tab of space.tabs) where.set(tab.id, { space, tab });
    const terms = this.filter.toLowerCase().split(/\s+/).filter(Boolean);
    const parent = new Map(terminals().map((t) => [t.address, t.parent ?? null]));
    const mine = panes().find((p) => p.terminal === this.source);
    const myRepo = mine?.cwd ? this.repo[mine.cwd] : null;
    const near = (r) => r.terminal === parent.get(this.source) ? "parent"
      : parent.get(r.terminal) === this.source ? "helper"
      : r.tab.id === here?.tab ? "this tab"
      : r.space.id === here?.space ? "this space"
      : myRepo && r.cwd && this.repo[r.cwd] === myRepo ? "same repo" : null;
    const rank = (r) => (r.near ? NEAR.indexOf(r.near) : NEAR.length);
    return panes()
      .filter((p) => p.terminal && where.has(p.tab) && (this.all || p.status))
      .map((p) => ({ ...p, ...where.get(p.tab) }))
      .map((r) => ({ ...r, near: r.terminal === this.source ? null : near(r) }))
      .map((r) => ({ ...r, text: [r.space.name, r.tab.name, r.name, r.title, r.cwd, r.program?.name, r.app, r.terminal].filter(Boolean).join(" · ") }))
      .filter((r) => terms.every((term) => r.text.toLowerCase().includes(term)))
      .map((r, i) => ({ r, i }))
      .sort((a, b) => rank(a.r) - rank(b.r) || a.i - b.i)
      .map(({ r }) => r);
  }

  pick(r, copy) {
    if (!r) return;
    const reference = `hc ${r.terminal}`;
    this.close();
    if (copy) {
      exec("sh", ["-c", 'printf "%s" "$1" | pbcopy', "sh", reference]).catch((e) => notify(`Copy failed: ${e}`));
      return;
    }
    if (!this.source) return notify("No terminal to type into");
    for (const ch of reference) run("terminal.send_key", { terminal: this.source, keys: ch === " " ? "space" : ch });
  }

  render() {
    const t = theme();
    const rows = this.rows();
    this.at = Math.max(0, Math.min(this.at, rows.length - 1));
    // The popup is as tall as its content, so the list sets its own height (as Herdr's picker does).
    const height = Math.min(MAX_ROWS * ROW, Math.max(ROW, rows.length * ROW));
    const maxScroll = Math.max(0, rows.length * ROW - height);
    if (this.at * ROW < this.scroll) this.scroll = this.at * ROW;
    if ((this.at + 1) * ROW > this.scroll + height) this.scroll = (this.at + 1) * ROW - height;
    this.scroll = Math.max(0, Math.min(this.scroll, maxScroll));
    const first = Math.floor(this.scroll / ROW);
    const shown = rows.slice(first, first + Math.ceil(height / ROW) + 1);

    const row = (r, i) => h_flex()
      .id(`pp-${r.terminal}`)
      .absolute().left(0).right(0).top(i * ROW - this.scroll).h(ROW)
      .px(10).gap(10).items_center().rounded(7).cursor_pointer()
      .when(i === this.at, (el) => el.bg(t.hover))
      .hover((s) => s.bg(t.hover))
      .on_click(() => this.pick(r, false))
      .child(div().w(12).flex_none().text_color(t[r.status] ?? t.dim).child(r.status === "idle" ? "○" : r.status ? "●" : "·"))
      .child(div().w(150).flex_none().truncate().text_color(t.dim).child(`${r.space.name} › ${r.tab.name}`))
      .child(div().flex_1().truncate().text_color(t.foreground).when(r.terminal === this.source, (d) => d.font_semibold()).child(r.name || r.title || r.program?.name || ""))
      .when(Boolean(r.near), (el) => el.child(div().flex_none().px(6).rounded(4).bg(t.hover).text_size(10.5).text_color(t.muted ?? t.dim).child(r.near)))
      .child(div().text_size(11).text_color(t.dim).child(`${r.program?.name ?? ""}  ${r.terminal}`));

    return v_flex()
      .id("pane-picker")
      .track_focus(this.handle)
      .w_full().min_h(0).p(18).gap(10)
      .bg(t.popover).text_size(13)
      .on_key_down((e, cx) => {
        const k = e.key;
        if (k === "escape") return this.close();
        if (k === "down") this.at = Math.min(this.at + 1, rows.length - 1);
        else if (k === "up") this.at = Math.max(this.at - 1, 0);
        else if (k === "y" && e.modifiers.control) return this.pick(rows[this.at], true);
        else if (k === "t" && e.modifiers.control) {
          this.all = !this.all;
          this.at = 0;
        } else return;
        cx.stop_propagation();
        cx.notify();
      })
      .child(h_flex().items_center()
        .child(div().flex_1().text_size(15).font_semibold().text_color(t.foreground).child(this.all ? "Insert a terminal" : "Insert an agent"))
        .child(div().text_size(11).text_color(t.dim).child("Enter insert · ⌃Y copy · ⌃T agents/all · Esc")))
      .child(h_flex().h(36).flex_none().px(10).items_center().rounded(9).border_1().border_color(t.accent).bg(t.background)
        .child(Input.new(this.input).flex_1().h_full().text_size(12.8).text_color(t.foreground)))
      .child(v_flex()
        .id("pp-list")
        .h(height).flex_none().relative().overflow_hidden().mb(6)
        .on_scroll_wheel((e, cx) => {
          this.scroll = Math.max(0, Math.min(this.scroll - e.delta.y, maxScroll));
          cx.notify();
        })
        .when(!rows.length, (el) => el.child(div().p(10).text_color(t.dim).child(this.all ? "No terminals match" : "No agents match (⌃T: every terminal)")))
        .children(shown.map((r, j) => row(r, first + j))));
  }
}
