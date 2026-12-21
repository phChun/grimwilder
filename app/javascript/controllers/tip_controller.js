import { Controller } from "@hotwired/stimulus"

// What an icon does, on hover or keyboard focus: its data-tip in a tooltip in
// the top layer (a manual popover, styled like the faces' .face-tip), so the
// chat bar's clipping can't hide it. Above the element, kept on screen, since
// the bar sits along the bottom. Only where the bar is docked: elsewhere the
// buttons have words.
export default class extends Controller {
  connect() {
    this.tip = document.createElement("div")
    this.tip.className = "face-tip"
    this.tip.popover = "manual"
    this.tip.setAttribute("role", "tooltip")
    this.show = this.show.bind(this)
    this.hide = this.hide.bind(this)
    this.element.addEventListener("mouseover", this.show)
    this.element.addEventListener("focusin", this.show)
    this.element.addEventListener("mouseout", this.hide)
    this.element.addEventListener("focusout", this.hide)
    this.element.addEventListener("click", this.hide)
    window.addEventListener("scroll", this.hide, { passive: true, capture: true })
  }

  disconnect() {
    this.element.removeEventListener("mouseover", this.show)
    this.element.removeEventListener("focusin", this.show)
    this.element.removeEventListener("mouseout", this.hide)
    this.element.removeEventListener("focusout", this.hide)
    this.element.removeEventListener("click", this.hide)
    window.removeEventListener("scroll", this.hide, { capture: true })
    this.tip.remove()
  }

  show(event) {
    const target = event.target.closest("[data-tip]")
    if (!target || !this.element.contains(target) || !this.docked) return
    if (event.type === "focusin" && !target.matches(":focus-visible")) return
    this.target = target
    // A morph refresh drops nodes the server didn't render, this one included.
    if (!this.tip.isConnected) document.body.append(this.tip)
    this.tip.textContent = target.dataset.tip
    if (!this.tip.matches(":popover-open")) this.tip.showPopover()
    const box = target.getBoundingClientRect()
    const width = this.tip.offsetWidth
    const left = Math.max(8, Math.min(box.left + box.width / 2 - width / 2, window.innerWidth - width - 8))
    this.tip.style.left = `${left}px`
    this.tip.style.top = `${box.top - this.tip.offsetHeight - 8}px`
  }

  hide(event) {
    if (event?.type === "mouseout" && this.target?.contains(event.relatedTarget)) return
    this.target = null
    if (this.tip?.matches(":popover-open")) this.tip.hidePopover()
  }

  get docked() {
    return document.body.dataset.layout === "compact" && window.matchMedia("(min-width: 64rem)").matches
  }
}
