import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// The modal that shows a page's <turbo-frame id="modal"> (shared/_frame_modal):
// a link with data-turbo-frame="modal" loads it, and this opens the dialog once
// it has, naming it after the page's heading. A form in it that saves closes
// it (it targets _top, so the page behind refreshes), unless it's marked
// data-modal-stay. Escape, the close button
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

  // A form that submits within the modal (data-modal-stay) shows its errors
  // there. Once it saves, it's redirected: to another modal step (a montage
  // back to ending the scene), which shows here as usual, or to a page whose
  // modal frame is empty (the GM table after a GM move). That one becomes the
  // whole page from the response already fetched, keeping its toast, and the
  // modal closes. fetched() keeps the redirect; rendering() decides.
  fetched(event) {
    const response = event.detail.fetchResponse
    this.redirect = response?.redirected && event.target.closest("form") ? { location: response.location, html: response.responseHTML, statusCode: response.statusCode } : null
  }

  rendering(event) {
    if (event.target !== this.frameTarget) return
    const redirect = this.redirect
    this.redirect = null
    if (!redirect || event.detail.newFrame.children.length > 0) return

    event.preventDefault()
    this.close()
    redirect.html.then((responseHTML) => {
      Turbo.visit(redirect.location, { action: "advance", response: { statusCode: redirect.statusCode, redirected: true, responseHTML } })
    })
  }

  // A redirect to a page with no modal frame at all becomes the whole page too.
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
