import { Controller } from "@hotwired/stimulus"

// Filters a catalog page's cards as you type (the crucibles, the bestiary):
// every word must appear in the card's data-search, so "lighthouse" finds the
// crucibles that can roll it. An optional facet select (the bestiary's roles)
// narrows to cards whose data-facet matches. Groups with no matches are hidden.
export default class extends Controller {
  static targets = ["query", "facet", "item", "group", "count", "empty"]
  static values = { noun: { type: String, default: "items" } }

  filter() {
    const words = this.queryTarget.value.toLowerCase().split(/\s+/).filter(Boolean)
    const facet = this.hasFacetTarget ? this.facetTarget.value : ""
    let shown = 0

    this.groupTargets.forEach((group) => {
      let matches = 0
      group.querySelectorAll("[data-catalog-filter-target=item]").forEach((item) => {
        const match = words.every((word) => item.dataset.search.includes(word)) && (!facet || item.dataset.facet === facet)
        item.hidden = !match
        if (match) matches++
      })
      group.hidden = matches === 0
      shown += matches
    })

    const filtering = words.length > 0 || facet !== ""
    this.countTarget.textContent = filtering ? `${shown} of ${this.itemTargets.length} ${this.nounValue} match` : ""
    this.emptyTarget.hidden = shown > 0
  }
}
