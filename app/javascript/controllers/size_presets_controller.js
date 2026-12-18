import { Controller } from "@hotwired/stimulus"

// The pool form's dice: the common sizes are radios that set the number box,
// and typing a size (or the bestiary picker setting one) lights its radio.
export default class extends Controller {
  static targets = ["preset", "input"]

  connect() {
    this.sync()
  }

  pick(event) {
    this.inputTarget.value = event.target.value
  }

  sync() {
    this.presetTargets.forEach((preset) => { preset.checked = preset.value === this.inputTarget.value })
  }
}
