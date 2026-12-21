import { Controller } from "@hotwired/stimulus"

// A chat line's ⋯ (messages/_message) toggles its popup through popovertarget,
// so a second click closes it. The popup is in the top layer, so the chat's scroller can't clip it. It opens below the button,
// or above it when there's no room, kept on screen. Clicking outside or
// Escape closes it (the browser's own light dismiss), and so does scrolling.
const MARGIN = 8

export default class extends Controller {
  static targets = ["toggle", "panel"]

  toggled(event) {
    const open = event.newState === "open"
    this.toggleTarget.setAttribute("aria-expanded", open)
    if (open) {
      this.place()
      window.addEventListener("scroll", this.hide, { passive: true, capture: true })
    } else {
      window.removeEventListener("scroll", this.hide, { capture: true })
    }
  }

  disconnect() {
    window.removeEventListener("scroll", this.hide, { capture: true })
  }

  // Fixed in place, it would drift from its line as the chat scrolls.
  hide = (event) => {
    if (this.panelTarget.contains(event.target)) return
    this.panelTarget.hidePopover()
  }

  place() {
    const panel = this.panelTarget
    const button = this.toggleTarget.getBoundingClientRect()
    const { offsetWidth: width, offsetHeight: height } = panel
    const below = button.bottom + 4
    const top = below + height > window.innerHeight - MARGIN ? button.top - height - 4 : below
    const left = Math.max(MARGIN, Math.min(button.left, window.innerWidth - width - MARGIN))
    panel.style.top = `${Math.max(MARGIN, top)}px`
    panel.style.left = `${left}px`
  }
}
