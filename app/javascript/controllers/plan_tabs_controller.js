import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// The adventure editor's tabs (adventures#show): a row of links while they fit
// on one line, otherwise (a phone, or more groups of scenes than the row holds)
// a select of the same tabs, which goes to the one picked. Without JavaScript
// the row just wraps.
export default class extends Controller {
  static targets = ["links", "select"]

  connect() {
    this.observer = new ResizeObserver(() => this.fit())
    this.observer.observe(this.element)
    this.fit()
  }

  disconnect() {
    this.observer?.disconnect()
  }

  // Measured with the row showing: folded when the last tab wraps below the first.
  fit() {
    this.element.classList.remove("adventure-tabs--folded")
    const links = [...this.linksTarget.children]
    const wraps = links.length > 1 && links.at(-1).offsetTop > links[0].offsetTop
    this.element.classList.toggle("adventure-tabs--folded", wraps)
  }

  go() {
    if (this.selectTarget.value !== window.location.pathname + window.location.search) Turbo.visit(this.selectTarget.value)
  }
}
