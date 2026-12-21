import { Controller } from "@hotwired/stimulus"

// Opens a page in the modal (shared/_frame_modal) as soon as it lands: the
// layout renders one when a redirect asked for it (flash[:open_modal]), as
// starting a scene with a story question does for the story roll. It loads
// the modal's frame, which opens once loaded, then removes itself.
export default class extends Controller {
  static values = { url: String }

  // After this frame's paint: landing from a form's redirect, Turbo is still
  // finishing the visit, and a frame load started now can be dropped.
  connect() {
    const url = this.urlValue
    this.element.remove()
    requestAnimationFrame(() => setTimeout(() => {
      const frame = document.getElementById("modal")
      if (frame && url) frame.src = url
    }))
  }
}
