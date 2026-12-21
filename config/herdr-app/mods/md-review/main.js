// md-review: a rendered Markdown file in a pane, with notes on selected text
// that go to an agent as its next message.
//
// props: { file: absolute path, terminal?: agent to send notes to }
// Without a terminal (or when it is no agent), notes go to the agent in this
// pane's tab, then this space. Clicking the target opens a menu of agents;
// hovering one marks its pane (the my-sheet-pane header turns red, through the
// shared "md-review.highlight" value). Notes are kept per file until sent or
// cleared.
import { View, div } from "gpui-kit";
import { v_flex, h_flex, TextView, InputState, Input } from "gpui-base";
import { readTextFile, watchFolder, theme, props, agents, focused, hc, checking, shared, setShared, panes, spaces } from "herdr";

const basename = (p) => p.split("/").pop();
const dirname = (p) => p.slice(0, p.lastIndexOf("/")) || "/";
const lineOf = (text, offset) => text.slice(0, offset).split("\n").length;

export default class MdReview extends View {
  init(initProps, cx) {
    const p = props() ?? initProps ?? {};
    this.file = p.file ?? null;
    this.wanted = p.terminal ?? null;
    this.propTab = p.tab ?? null;
    this.initFocus = focused();
    this.text = "";
    this.error = null;
    this.sel = null;
    this.status = null;
    this.picked = null;
    this.picking = false;
    this.showNotes = true;
    this.notes = this.load();

    this.input = InputState.new({ placeholder: "Comment on the selection…" });
    this.input.on("submit", (_e, cx) => this.addNote(cx));
    this.handle = cx.focus_handle();

    if (!this.file) { this.error = "No file given (props.file)."; return; }
    cx.spawn(async (cx) => { await this.reload(); cx.notify(); });
    if (checking()) return;
    cx.spawn(async (cx) => {
      for (;;) {
        this.watch = watchFolder(dirname(this.file));
        const changed = await this.watch;
        if (!changed.length) return; // cancelled
        if (changed.some((c) => c === this.file || c === dirname(this.file))) {
          await this.reload();
          cx.notify();
        }
      }
    });
  }

  async close() {
    this.watch?.cancel();
    this.mark(null);
  }

  // ---- notes ----------------------------------------------------------------

  load() {
    try { return JSON.parse(localStorage.getItem(`notes:${this.file}`) ?? "[]"); } catch { return []; }
  }

  save() {
    if (this.notes.length) localStorage.setItem(`notes:${this.file}`, JSON.stringify(this.notes));
    else localStorage.removeItem(`notes:${this.file}`);
  }

  async reload() {
    try {
      const text = await readTextFile(this.file);
      if (text === null) { this.error = `Can't read ${this.file}`; return; }
      this.text = text;
      this.error = null;
      this.reanchor();
    } catch (e) {
      this.error = String(e);
    }
  }

  // Keep each note on its passage after the file changes: same place if the
  // text is still there, else the nearest copy of it, else mark it moved.
  reanchor() {
    for (const n of this.notes) {
      if (this.text.slice(n.start, n.end) === n.source) { n.moved = false; continue; }
      let best = -1;
      for (let i = this.text.indexOf(n.source); i !== -1; i = this.text.indexOf(n.source, i + 1)) {
        if (best === -1 || Math.abs(i - n.start) < Math.abs(best - n.start)) best = i;
      }
      if (best === -1) { n.moved = true; continue; }
      n.end = best + n.source.length;
      n.start = best;
      n.moved = false;
    }
    this.save();
  }

  select(sel, cx) {
    // Moving the keyboard to the comment box clears the text selection too, so
    // a cleared selection means nothing here; clicks are handled in pressDoc.
    if (!sel?.range) return;
    this.sel = sel;
    this.status = null;
    this.input.focus();
    cx.notify();
  }

  // A press in the document drops a pending selection unless a comment is
  // under way (then Esc or the Esc button cancels). Dragging out a new
  // selection replaces it once it settles.
  pressDoc(cx) {
    if (this.picking) this.togglePicker(cx);
    if (this.sel && !this.input.value().trim()) this.cancel(cx);
  }

  addNote(cx) {
    const body = this.input.value().trim();
    if (!this.sel || !body) return;
    const { start, end } = this.sel.range;
    this.notes.push({ start, end, source: this.text.slice(start, end), quote: this.sel.text, body, moved: false });
    this.notes.sort((a, b) => a.start - b.start);
    this.save();
    this.sel = null;
    this.input.set_value("");
    this.handle.focus();
    cx.notify();
  }

  cancel(cx) {
    this.sel = null;
    this.input.set_value("");
    this.handle.focus();
    cx.notify();
  }

  remove(i, cx) {
    this.notes.splice(i, 1);
    this.save();
    cx.notify();
  }

  // ---- sending --------------------------------------------------------------

  // This copy's tab: from props, else the only md-review pane showing this
  // file, else the focused tab when it started.
  get tab() {
    if (this.propTab) return this.propTab;
    const mine = panes().filter((p) => p.mod === "md-review");
    if (mine.length === 1) return mine[0].tab;
    const focusedTab = focused()?.tab;
    if (mine.some((p) => p.tab === focusedTab)) return focusedTab;
    return this.initFocus?.tab ?? null;
  }

  get space() {
    const a = agents().find((a) => a.tab === this.tab);
    if (a) return a.space;
    const sp = spaces().find((s) => (s.tabs ?? []).some((t) => (t.id ?? t) === this.tab));
    return sp?.id ?? this.initFocus?.space ?? null;
  }

  candidates() {
    const all = agents();
    const tab = all.filter((a) => a.tab === this.tab);
    const space = all.filter((a) => a.space === this.space && a.tab !== this.tab);
    return [...tab, ...space];
  }

  target() {
    const all = agents();
    for (const want of [this.picked, this.wanted]) {
      const a = want && all.find((a) => a.address === want);
      if (a) return a;
    }
    return this.candidates()[0] ?? null;
  }

  // Mark a pane as the send target (or clear the mark with null).
  mark(pane) {
    const now = shared("md-review.highlight") ?? null;
    if (pane === now) return;
    if (pane === null && now !== this.marked) return; // another copy's mark
    this.marked = pane;
    setShared("md-review.highlight", pane);
  }

  togglePicker(cx) {
    this.picking = !this.picking;
    this.mark(this.picking ? this.target()?.pane ?? null : null);
    cx.notify();
  }

  pick(agent, cx) {
    this.picked = agent.address;
    this.picking = false;
    this.mark(null);
    cx.notify();
  }

  feedback() {
    const name = basename(this.file);
    const lines = [`Review notes on ${name} (${this.file}). Please address each one:`, ""];
    this.notes.forEach((n, i) => {
      const a = lineOf(this.text, n.start), b = lineOf(this.text, Math.max(n.start, n.end - 1));
      const where = n.moved ? `${name} (passage no longer found)` : a === b ? `${name}:${a}` : `${name}:${a}-${b}`;
      lines.push(`${i + 1}. ${where}`);
      const quote = n.quote.length > 300 ? n.quote.slice(0, 300) + "…" : n.quote;
      for (const q of quote.split("\n")) lines.push(`   > ${q}`);
      for (const c of n.body.split("\n")) lines.push(`   ${c}`);
      lines.push("");
    });
    return lines.join("\n").trimEnd();
  }

  send(cx) {
    if (!this.notes.length) return;
    const text = this.feedback();
    const to = this.target();
    if (!to) {
      cx.write_to_clipboard(text);
      this.status = "No agent found here: copied the notes instead.";
      cx.notify();
      return;
    }
    this.status = `Sending to ${to.title || to.address}…`;
    cx.notify();
    cx.spawn(async (cx) => {
      const r = await hc(["send", to.address, text]);
      if (r.code === 0) {
        this.notes = [];
        this.save();
        this.status = `Sent to ${to.title || to.address}.`;
      } else {
        this.status = `Send failed: ${(r.stderr || r.stdout).trim()}`;
      }
      cx.notify();
    });
  }

  // ---- view -----------------------------------------------------------------

  button(id, label, t, onClick, primary = false) {
    return div().id(id).px(10).py(4).rounded(6).text_size(12).cursor_pointer()
      .bg(primary ? t.solid : t.raised).text_color(primary ? t.solid_foreground : t.foreground)
      .hover((s) => s.bg(primary ? t.accent : t.hover))
      .on_click((_e, cx) => onClick(cx))
      .child(label);
  }

  header(t) {
    const to = this.target();
    const n = this.notes.length;
    return h_flex().px(14).py(8).gap(10).items_center().border_b(1).border_color(t.border).bg(t.chrome)
      .child(div().text_size(13).font_semibold().child(this.file ? basename(this.file) : "md-review"))
      .child(div().flex_1().text_size(11.5).text_color(t.dim).truncate().child(this.file ? dirname(this.file) : ""))
      .child(div().id("md-target").px(8).py(3).rounded(6).text_size(11.5).cursor_pointer()
        .text_color(this.picking ? t.foreground : t.muted).when(this.picking, (el) => el.bg(t.raised))
        .hover((s) => s.bg(t.hover).text_color(t.foreground))
        .on_click((_e, cx) => this.togglePicker(cx))
        .child(to ? `To ${this.agentName(to)} ▾` : "To clipboard ▾"))
      .when(n > 0, (el) => el
        .child(this.button("md-toggle", this.showNotes ? `${n} note${n > 1 ? "s" : ""} ▾` : `${n} note${n > 1 ? "s" : ""} ▸`, t, (cx) => { this.showNotes = !this.showNotes; cx.notify(); }))
        .child(this.button("md-send", "Send", t, (cx) => this.send(cx), true)));
  }

  agentName(a) {
    const title = a.title && !/^t\d+$/.test(a.title) ? a.title : null;
    return a.app ?? title ?? a.address;
  }

  picker(t) {
    const all = agents();
    const here = all.filter((a) => a.tab === this.tab);
    const rest = all.filter((a) => a.space === this.space && a.tab !== this.tab);
    const current = this.target()?.address;
    const row = (a, dim) => h_flex().id(`md-pick-${a.address}`).px(14).py(6).gap(10).items_center().cursor_pointer()
      .when(a.address === current, (el) => el.bg(t.selected))
      .hover((s) => s.bg(t.blocked + "33"))
      .on_hover((hovered, _cx) => this.mark(hovered ? a.pane : current ? this.target().pane : null))
      .on_click((_e, cx) => this.pick(a, cx))
      .child(div().w(12).text_size(12).text_color(t.accent).child(a.address === current ? "✓" : ""))
      .child(div().text_size(12.5).text_color(dim ? t.muted : t.foreground).child(this.agentName(a)))
      .child(div().flex_1().truncate().text_size(11.5).text_color(t.dim)
        .child([a.address, dim ? a.tab_name || `tab ${a.tab_index + 1}` : null, a.status].filter(Boolean).join(" · ")));
    return v_flex().id("md-picker").max_h(260).overflow_y_scrollbar().border_b(1).border_color(t.border).bg(t.popover)
      .when(here.length === 0, (el) => el.child(div().px(14).py(6).text_size(12).text_color(t.dim).child("No agent in this tab")))
      .children(here.map((a) => row(a, false)))
      .when(rest.length > 0, (el) => el
        .child(div().px(14).pt(6).pb(2).text_size(10.5).font_medium().text_color(t.dim).child("Elsewhere in this space"))
        .children(rest.map((a) => row(a, true))));
  }

  composer(t) {
    const quote = this.sel.text.length > 160 ? this.sel.text.slice(0, 160) + "…" : this.sel.text;
    return v_flex().px(14).py(10).gap(6).border_t(1).border_color(t.border).bg(t.chrome)
      .child(div().text_size(12).text_color(t.muted).border_l(2).border_color(t.accent).pl(8).child(quote.replace(/\s+/g, " ")))
      .child(h_flex().gap(8).items_center()
        .child(Input.new(this.input).flex_1().h(32).px(10).rounded(6).border(1).border_color(t.input).bg(t.background))
        .child(this.button("md-add", "Add", t, (cx) => this.addNote(cx), true))
        .child(this.button("md-cancel", "Esc", t, (cx) => this.cancel(cx))));
  }

  notesPanel(t) {
    return v_flex().id("md-notes").max_h(240).overflow_y_scrollbar().border_t(1).border_color(t.border).bg(t.chrome)
      .children(this.notes.map((n, i) => h_flex().id(`md-note-${i}`).px(14).py(6).gap(10).items_start()
        .border_b(1).border_color(t.border)
        .child(div().w(52).text_size(11.5).text_color(n.moved ? t.blocked : t.dim)
          .child(n.moved ? "moved" : `L${lineOf(this.text, n.start)}`))
        .child(v_flex().flex_1().gap(2)
          .child(div().text_size(11.5).text_color(t.dim).truncate().child(n.quote.replace(/\s+/g, " ")))
          .child(div().text_size(12.5).child(n.body)))
        .child(div().id(`md-del-${i}`).px(6).text_size(12).text_color(t.dim).cursor_pointer()
          .hover((s) => s.text_color(t.foreground))
          .on_click((_e, cx) => this.remove(i, cx))
          .child("✕"))));
  }

  render(cx) {
    const t = theme();
    let doc = TextView.markdown("md-doc", this.error ? `**${this.error}**` : this.text)
      .selectable(true).scrollable(true).size_full()
      .on_selection_change((sel, cx) => this.select(sel, cx));
    for (const n of this.notes) if (!n.moved) doc = doc.highlight_range(n.start, n.end, t.selection);
    if (this.sel?.range) doc = doc.highlight_range(this.sel.range.start, this.sel.range.end, t.accent + "55");

    return v_flex().id("md-review").size_full().bg(t.background).text_color(t.foreground)
      .track_focus(this.handle)
      .on_key_down((e, cx) => {
        if (e.key !== "escape") return;
        if (this.picking) this.togglePicker(cx);
        else if (this.sel) this.cancel(cx);
        else return;
        cx.stop_propagation();
      })
      .child(this.header(t))
      .when(this.picking, (el) => el.child(this.picker(t)))
      .child(div().id("md-doc-area").flex_1().min_h(0).px(28).py(16)
        .on_mouse_down("left", (_e, cx) => this.pressDoc(cx))
        .child(doc))
      .when(this.notes.length > 0 && this.showNotes, (el) => el.child(this.notesPanel(t)))
      .when(!!this.sel, (el) => el.child(this.composer(t)))
      .when(!!this.status, (el) => el.child(div().px(14).py(5).text_size(11.5).text_color(t.muted).bg(t.chrome).child(this.status)));
  }
}
