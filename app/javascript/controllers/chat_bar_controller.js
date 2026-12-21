import { Controller } from "@hotwired/stimulus"

// The Compact layout (identities.layout, on <body data-layout>): on a big
// screen the table's rail sits along the bottom of the page as one bar: a
// count of unread lines and the newest one, Show, suspense, and the tools.
// Opening it adds the lines and the composer above the bar, over the page;
// pinning it keeps it open and moves the page up out of its way (CSS pads
// the body). Open and pinned are kept per campaign in this browser,
// so the chat stays as you left it from page to page. Elsewhere (Classic, or a
// narrow window) CSS ignores all of this and the rail is the usual column.
//
// The count comes from feed_controller.js (feed:unread), which already knows
// what's unread: lines that weren't on screen, and a folded bar shows none.
// Each private conversation has a face, in the bar and beside Show, with its
// own count; clicking one opens the chat on that conversation (the feed picks
// it in Show, and says so back with feed:filtered).
export default class extends Controller {
  static targets = ["bar", "toggle", "count", "latest", "pin", "face", "views", "journals", "journalFrame", "journalButton"]
  static values = { key: String }

  connect() {
    this.state = this.load()
    this.apply()
    this.preview()
    // The feed may have counted before this connected: ask again.
    this.dispatch("ready")
    // Docked, Show has no Everything: start on Story instead.
    if (this.docked() && this.element.querySelector(".feed__filter-select")?.value === "all") this.dispatch("thread", { detail: { view: "story" } })
    this.onKey = (event) => {
      if (event.key === "Escape" && this.hasJournalsTarget && !this.journalsTarget.hidden) return this.toggleJournals()
      if (event.key === "Escape" && this.state.open && !this.state.pinned && this.docked()) this.fold()
    }
    document.addEventListener("keydown", this.onKey)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKey)
  }

  toggle() {
    if (this.state.open) this.fold()
    else this.open()
  }

  open() {
    this.state.open = true
    this.changed()
    this.element.querySelector(".composer__input")?.focus({ preventScroll: true })
  }

  fold({ focus = this.barTarget } = {}) {
    this.state = { open: false, pinned: false }
    this.changed()
    focus.focus({ preventScroll: true })
  }

  togglePin() {
    this.state.pinned = !this.state.pinned
    this.state.open = true
    this.changed()
  }

  // The journal drawer: over the page, above the bar or the open chat. Its
  // frame loads the first time (then reloads each time, so it's fresh).
  toggleJournals() {
    const open = this.journalsTarget.hidden
    this.journalsTarget.hidden = !open
    this.apply()
    if (open) {
      const frame = this.journalFrameTarget
      if (frame.src) frame.reload()
      else frame.src = frame.dataset.src
      this.journalsTarget.querySelector(".close-button")?.focus({ preventScroll: true })
    }
  }

  // A conversation's face, and Story, Table talk or Dice, toggle the chat:
  // the view that's open folds it; any other opens the chat on that view.
  openThread(event) {
    if (this.choose(event.currentTarget.dataset.thread, event.currentTarget)) {
      this.element.querySelector(".composer__input")?.focus({ preventScroll: true })
    }
  }

  // On click, not change: clicking the view already picked changes nothing.
  show(event) {
    this.choose(event.target.value, event.target)
  }

  // Opens the chat on view, or folds it when that view is already open. True if it opened.
  choose(view, button) {
    if (this.state.open && view === this.element.querySelector(".feed__filter-select")?.value) {
      this.fold({ focus: button })
      return false
    }
    if (!this.state.open) {
      this.state.open = true
      this.save()
      this.apply()
    }
    this.dispatch("thread", { detail: { view } })
    return true
  }

  // Show changed: check its button, or light the conversation's face.
  filtered({ detail: { view } }) {
    this.faceTargets.forEach((face) => face.setAttribute("aria-current", face.dataset.thread === view))
    if (this.hasViewsTarget) this.viewsTarget.querySelectorAll("input").forEach((input) => { input.checked = input.value === view })
  }

  // Lines that arrived, or a different count: the newest line and the counts.
  unread({ detail: { total, byView = {} } }) {
    this.element.querySelectorAll(".show-views__count").forEach((count) => {
      const n = byView[count.dataset.view] || 0
      count.hidden = !n
      count.textContent = n
    })
    this.faceTargets.forEach((face) => {
      const count = face.querySelector(".thread-face__count")
      const n = byView[face.dataset.thread] || 0
      count.hidden = !n
      count.textContent = n
      face.setAttribute("aria-label", n ? `${face.dataset.tip}: ${n} unread` : face.dataset.tip)
    })
    this.countTarget.hidden = !total
    this.countTarget.textContent = total
    this.barTarget.setAttribute("aria-label", total ? `Table chat: ${total} unread` : "Table chat")
    this.preview()
  }

  // Also after a morph, which renders the rail's classes as the server sent them.
  apply() {
    const { open, pinned } = this.state
    this.element.classList.toggle("table-rail--bar-open", open)
    this.element.classList.toggle("table-rail--bar-pinned", pinned)
    if (this.hasJournalsTarget) {
      const journals = !this.journalsTarget.hidden
      this.element.classList.toggle("table-rail--journals", journals)
      this.journalButtonTargets.forEach((button) => button.setAttribute("aria-expanded", journals))
    }
    this.barTarget.setAttribute("aria-expanded", open)
    if (this.hasToggleTarget) {
      const label = open ? "Fold the chat away" : "Open the table chat"
      this.toggleTarget.setAttribute("aria-label", label)
      this.toggleTarget.dataset.tip = label
      this.toggleTarget.setAttribute("aria-expanded", open)
    }
    if (this.hasPinTarget) {
      this.pinTarget.setAttribute("aria-pressed", pinned)
      const label = pinned ? "Unpin: let the chat float over the page" : "Pin the chat open"
      this.pinTarget.setAttribute("aria-label", label)
      this.pinTarget.dataset.tip = label
    }
  }

  changed() {
    this.save()
    this.apply()
    // Lines now on screen are read, and the newest is in view.
    this.dispatch("toggled")
  }

  // The newest line that isn't a whisper (Everything leaves those out), as
  // plain text without its time: a roll as its heading and result ("Pip
  // custom roll: Messy"), anything else as its words.
  preview() {
    const lines = this.element.querySelectorAll(".feed__items > .feed-item:not(.feed-item--private)")
    const line = lines[lines.length - 1]
    if (!line) {
      this.latestTarget.textContent = ""
      return
    }
    const head = line.querySelector(".feed-roll__head")
    const outcome = [...line.classList].map((name) => name.match(/^feed-item--(perfect|messy|grim|disaster)$/)?.[1]).find(Boolean)
    const copy = (head || line).cloneNode(true)
    copy.querySelectorAll("time, form, .tag, .visually-hidden").forEach((node) => node.remove())
    const text = copy.textContent.replace(/\s+/g, " ").trim()
    this.latestTarget.textContent = head && outcome ? `${text}: ${outcome[0].toUpperCase()}${outcome.slice(1)}` : text
  }

  docked() {
    return document.body.dataset.layout === "compact" && getComputedStyle(this.element).position === "fixed"
  }

  load() {
    try {
      const saved = JSON.parse(localStorage.getItem(this.storageKey))
      if (saved) return { open: !!saved.open, pinned: !!saved.pinned }
    } catch {}
    return { open: false, pinned: false }
  }

  save() {
    try { localStorage.setItem(this.storageKey, JSON.stringify(this.state)) } catch {}
  }

  get storageKey() {
    return `chat-bar:${this.keyValue}`
  }
}
