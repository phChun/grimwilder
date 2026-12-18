import { Controller } from "@hotwired/stimulus"

// From the bestiary (shared/_bestiary_picker), on the challenge and pool forms:
// choosing a monster fetches its block (/bestiary/:key.json) and fills in the
// form's name, type, dice, traits and moves; choosing a tier sets the dice.
// The monster's traits become checkboxes, the first ones ticked, since a
// challenge keeps fewer than some monsters have. A closed fold of challenge
// details (the pool form's) opens to show what was filled in.
//
// It never overwrites what the GM typed: a text field is filled only while
// it's empty or still holds what this put there. Type and dice are settings,
// so they're always set. Fields fire input and change, so herb state (the pool
// form's dice) and the redrawn selects follow.
export default class extends Controller {
  static targets = ["monster", "tier", "traits", "checks", "name", "kind", "size", "trait", "move", "details"]
  static values = { url: String }

  connect() {
    this.filled = new Map()
  }

  async pick() {
    const key = this.monsterTarget.value
    this.monster = null
    this.checksTarget.replaceChildren()
    this.traitsTarget.hidden = true
    if (!key) return

    const response = await fetch(this.urlValue.replace("__key__", encodeURIComponent(key)), { headers: { Accept: "application/json" } })
    if (!response.ok || this.monsterTarget.value !== key) return
    this.monster = await response.json()

    if (this.hasDetailsTarget) this.detailsTarget.open = true
    if (this.hasNameTarget) this.put(this.nameTarget, this.monster.name)
    if (this.hasKindTarget) this.put(this.kindTarget, "task", { always: true })
    this.tier()
    this.moveTargets.forEach((input, index) => this.put(input, this.monster.moves[index] || ""))
    this.drawTraits(this.monster.traits)
  }

  tier() {
    const dice = this.tierTarget.selectedOptions[0]?.dataset.dice
    if (this.monster && dice && this.hasSizeTarget) this.put(this.sizeTarget, dice, { always: true })
  }

  traitsChanged() {
    const boxes = [...this.checksTarget.querySelectorAll("input")]
    const chosen = boxes.filter((box) => box.checked)
    boxes.forEach((box) => { box.disabled = !box.checked && chosen.length >= this.traitTargets.length })
    this.traitTargets.forEach((input, index) => this.put(input, chosen[index]?.value || ""))
  }

  drawTraits(traits) {
    traits.forEach((trait, index) => {
      const label = document.createElement("label")
      label.className = "check"
      const box = document.createElement("input")
      box.type = "checkbox"
      box.value = trait
      box.checked = index < this.traitTargets.length
      box.dataset.action = "change->bestiary-picker#traitsChanged"
      label.append(box, " ", trait)
      this.checksTarget.append(label)
    })
    this.traitsTarget.hidden = traits.length === 0
    this.traitsChanged()
  }

  put(field, value, { always = false } = {}) {
    if (!always && field.value !== "" && field.value !== this.filled.get(field)) return

    field.value = value
    this.filled.set(field, value)
    field.dispatchEvent(new Event("input", { bubbles: true }))
    field.dispatchEvent(new Event("change", { bubbles: true }))
  }
}
