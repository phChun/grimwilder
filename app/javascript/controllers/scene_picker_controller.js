import { Controller } from "@hotwired/stimulus"

// Start scene's picker (campaigns/scenes/new): picking a scene's card (a radio) shows that
// scene in full beside the grid, with its Start button. Picking starts nothing. On a narrow
// screen, where the scene sits below the grid, it's scrolled into view.
export default class extends Controller {
  static targets = ["detail"]

  show(event) {
    const id = event.target.value
    let shown
    this.detailTargets.forEach((detail) => {
      const match = detail.dataset.plan === id
      detail.classList.toggle("scene-detail--shown", match)
      if (match) shown = detail
    })
    if (shown && event.isTrusted && window.matchMedia("(max-width: 51.99rem)").matches) {
      shown.scrollIntoView({ block: "nearest" })
    }
  }
}
