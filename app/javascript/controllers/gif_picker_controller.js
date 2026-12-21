import { Controller } from "@hotwired/stimulus"

// The chat box's GIF picker (campaigns/_table_rail, Klipy): a popover in the
// top layer, above the GIF button, so the rail can't clip it. Opening it
// shows KLIPY's trending GIFs; typing searches (debounced), through our
// server (Campaigns::GifsController, with our KLIPY key), never KLIPY
// directly; results show as KLIPY ordered them. Picking one puts its slug,
// and the search that found it, in the form's hidden fields and sends it,
// with whatever's in the box, in the view Show is on; the server looks it up
// with KLIPY again (Message::Gif) and tells KLIPY it was shared.
const MARGIN = 8

export default class extends Controller {
  static targets = ["field", "query", "toggle", "panel", "search", "results", "status"]
  static values = { url: String }

  disconnect() {
    this.request?.abort()
    clearTimeout(this.timer)
  }

  toggled(event) {
    if (event.newState !== "open") return
    this.place()
    this.searchTarget.focus()
    if (!this.loaded) this.load("")
  }

  search() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.load(this.searchTarget.value.trim()), 300)
  }

  // The search box sits inside the chat's form: Enter searches now, not sends.
  keydown(event) {
    if (event.key !== "Enter") return
    event.preventDefault()
    clearTimeout(this.timer)
    this.load(this.searchTarget.value.trim())
  }

  async load(query) {
    this.request?.abort()
    this.request = new AbortController()
    this.query = query
    this.statusTarget.textContent = "Finding GIFs…"
    try {
      const response = await fetch(`${this.urlValue}?q=${encodeURIComponent(query)}`, { headers: { Accept: "application/json" }, signal: this.request.signal })
      const { gifs = [], error } = await response.json()
      this.loaded = true
      this.render(gifs)
      this.statusTarget.textContent = error || (gifs.length ? "" : query ? `No GIFs for “${query}”.` : "GIFs aren't answering right now.")
    } catch (error) {
      if (error.name !== "AbortError") this.statusTarget.textContent = "GIFs aren't answering right now."
    }
  }

  // Built node by node: titles come from KLIPY.
  render(gifs) {
    this.resultsTarget.replaceChildren(...gifs.map((gif) => {
      const button = document.createElement("button")
      button.type = "button"
      button.className = "gif-picker__gif"
      button.dataset.slug = gif.slug
      button.dataset.action = "gif-picker#pick"
      button.setAttribute("aria-label", `Send “${gif.title}”`)
      const image = document.createElement("img")
      image.src = gif.preview
      image.alt = ""
      image.loading = "lazy"
      button.append(image)
      return button
    }))
    this.resultsTarget.scrollTop = 0
  }

  pick(event) {
    this.fieldTarget.value = event.currentTarget.dataset.slug
    this.queryTarget.value = this.query || ""
    this.body.required = false
    this.panelTarget.hidePopover()
    this.element.requestSubmit()
  }

  // Sent or not, the next message starts without a GIF.
  sent() {
    this.fieldTarget.value = ""
    this.queryTarget.value = ""
    this.body.required = true
  }

  // Above the button (the chat box sits low), kept on screen.
  place() {
    const panel = this.panelTarget
    const button = this.toggleTarget.getBoundingClientRect()
    const width = panel.offsetWidth
    const left = Math.max(MARGIN, Math.min(button.right - width, window.innerWidth - width - MARGIN))
    panel.style.left = `${left}px`
    panel.style.bottom = `${Math.max(MARGIN, window.innerHeight - button.top + 6)}px`
  }

  get body() {
    return this.element.querySelector("textarea[name=body]")
  }
}
