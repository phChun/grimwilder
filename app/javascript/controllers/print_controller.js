import { Controller } from "@hotwired/stimulus"

// The print page (characters/prints/show). Fits the first page on one sheet of paper: a long
// list of talents shrinks the talents' text (--pp-fit, down to FLOOR) until the page is no
// taller than its paper. The page on screen is the paper's size, so what fits here prints.
// Print opens the browser's print dialog.
const FLOOR = 0.72
const STEP = 0.02

export default class extends Controller {
  static targets = ["page"]

  async connect() {
    await document.fonts?.ready
    this.fit()
  }

  fit() {
    const page = this.pageTarget
    const paper = parseFloat(getComputedStyle(page).minHeight)
    let scale = 1
    page.style.setProperty("--pp-fit", scale)
    while (page.offsetHeight > paper + 1 && scale > FLOOR) {
      scale = Math.max(FLOOR, scale - STEP)
      page.style.setProperty("--pp-fit", scale)
    }
    page.dataset.fit = scale.toFixed(2)
  }

  print() {
    window.print()
  }
}
