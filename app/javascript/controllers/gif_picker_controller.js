import { Controller } from "@hotwired/stimulus"

// The chat box's GIF picker (campaigns/_table_rail, Klipy): a popover in the
// top layer, above the GIF button, so the rail can't clip it. Opening it
// shows KLIPY's trending GIFs; typing searches (debounced). KLIPY requires
// the browser to ask it directly, with the app key and a customer token
// (customer_id, meaningless to KLIPY), and to show results as given: in its
// order, none dropped. Picking one fills the form's gif[…] fields with what
// KLIPY gave (its URLs untouched) and sends it, with whatever's in the box,
// in the view Show is on; then tells KLIPY it was shared, as its docs ask.
const API = "https://api.klipy.com/api/v1"
const CONTENT_FILTER = "medium" // G and PG, KLIPY following Tenor's levels
const PER_PAGE = 24
const MARGIN = 8

export default class extends Controller {
  static targets = ["fields", "toggle", "panel", "search", "results", "status"]
  static values = { key: String, customer: String }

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
    const params = new URLSearchParams({ page: 1, per_page: PER_PAGE, customer_id: this.customerValue, content_filter: CONTENT_FILTER })
    if (query) params.set("q", query)
    try {
      const response = await fetch(`${API}/${this.keyValue}/gifs/${query ? "search" : "trending"}?${params}`, { signal: this.request.signal })
      if (!response.ok) throw new Error(`KLIPY answered ${response.status}`)
      const gifs = ((await response.json()).data?.data || []).map(toGif).filter(Boolean)
      this.loaded = true
      this.render(gifs)
      this.statusTarget.textContent = gifs.length ? "" : query ? `No GIFs for “${query}”.` : "No GIFs right now."
    } catch (error) {
      if (error.name !== "AbortError") this.statusTarget.textContent = "GIFs aren't answering right now."
    }
  }

  // Built node by node: titles come from KLIPY.
  render(gifs) {
    this.gifs = new Map(gifs.map((gif) => [gif.slug, gif]))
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
    const gif = this.gifs?.get(event.currentTarget.dataset.slug)
    if (!gif) return
    const { slug, title, url, still_url, width, height } = gif
    this.fieldsTarget.replaceChildren(...Object.entries({ slug, title, url, still_url, width, height }).map(([name, value]) => {
      const input = document.createElement("input")
      input.type = "hidden"
      input.name = `gif[${name}]`
      input.value = value ?? ""
      return input
    }))
    this.body.required = false
    this.panelTarget.hidePopover()
    this.element.requestSubmit()
    this.shared(slug)
  }

  // Sent or not, the next message starts without a GIF.
  sent() {
    this.fieldsTarget.replaceChildren()
    this.body.required = true
  }

  // KLIPY's share trigger: which GIF, the search that found it (none for
  // trending), and the same customer token. Nothing else; failures ignored.
  shared(slug) {
    fetch(`${API}/${this.keyValue}/gifs/share/${encodeURIComponent(slug)}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ customer_id: this.customerValue, q: this.query || "" })
    }).catch(() => {})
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

// One of KLIPY's items as the picker uses it: a small preview for the grid,
// and for the chat the "sm" size (about 220px) as WebP (else GIF), its still
// JPG for anyone who asked for less motion, and its size.
export function toGif(item) {
  const file = item?.file || {}
  const pick = (size, ...formats) => formats.map((format) => file[size]?.[format]).find((media) => media?.url)
  const moving = pick("sm", "webp", "gif") || pick("md", "webp", "gif")
  const preview = pick("xs", "webp", "gif") || moving
  if (!item?.slug || !moving) return null
  return {
    slug: item.slug,
    title: item.title || "A GIF",
    url: moving.url,
    still_url: (pick("sm", "jpg") || pick("md", "jpg"))?.url || "",
    width: moving.width,
    height: moving.height,
    preview: preview.url
  }
}
