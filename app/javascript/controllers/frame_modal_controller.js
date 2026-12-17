import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// The modal that shows a page's <turbo-frame id="modal"> (shared/_frame_modal):
// a link with data-turbo-frame="modal" loads it, and this opens the dialog once
// it has, naming it after the page's heading. A form in it that saves closes
// it (it targets _top, so the page behind refreshes); one marked
// data-modal-submit submits within it instead (fetched), and one marked
// data-modal-stay moves on to the next step in it. Escape, the close button
// or a click outside close it too. Closing empties the frame, so the next open
// loads it fresh.
export default class extends Controller {
  static targets = ["frame"]

  open(event) {
    if (event.target !== this.frameTarget) return
    const heading = this.frameTarget.querySelector("h1, h2")
    if (heading) this.element.setAttribute("aria-label", heading.textContent.trim())
    if (!this.element.open) this.element.showModal()
  }

  // A form marked data-modal-stay moves on within the modal instead (a
  // montage called while ending a scene goes back to ending it).
  submitted(event) {
    if (event.detail.success && !event.target.closest("[data-modal-stay]")) this.close()
  }

  // A form marked data-modal-submit submits within the modal, so a refusal
  // (422) shows there; once it saves, it's redirected, and that page (the GM
  // table after a GM move) becomes the whole page, from the response already
  // fetched, so its toast shows, and the modal closes. Caught before the frame
  // sees the response, so the frame is left as any close leaves it.
  fetched(event) {
    const response = event.detail.fetchResponse
    if (!response?.redirected || !event.target.closest?.("form[data-modal-submit]")) return

    event.preventDefault()
    this.close()
    response.responseHTML.then((responseHTML) => {
      Turbo.visit(response.location, { action: "advance", response: { statusCode: response.statusCode, redirected: true, responseHTML } })
    })
  }

  // A data-modal-stay form's redirect to a page with no modal frame becomes the
  // whole page too.
  missing(event) {
    if (event.target !== this.frameTarget) return
    event.preventDefault()
    this.close()
    event.detail.visit(event.detail.response)
  }

  close() {
    if (this.element.open) this.element.close()
  }

  closed() {
    this.frameTarget.removeAttribute("src")
    this.frameTarget.replaceChildren()
  }

  // A click on the backdrop lands on the dialog itself, outside its box.
  backdrop(event) {
    if (event.target !== this.element) return
    const box = this.element.getBoundingClientRect()
    const inside = event.clientX >= box.left && event.clientX <= box.right && event.clientY >= box.top && event.clientY <= box.bottom
    if (!inside) this.close()
  }
}
