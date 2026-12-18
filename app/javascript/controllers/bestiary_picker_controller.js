import { Controller } from "@hotwired/stimulus"

// From the bestiary (shared/_bestiary_picker), on the challenge and pool forms.
// Choosing a monster fetches its block (/bestiary/:key.json) and fills in the
// form's name, type, dice, traits and moves, and sets the role to its usual
// one. With no monster, choosing a role builds a foe from the combat kit
// (pg. 110): its moves, and its strengths as traits, with its weakness offered
// too. The tier sets the dice. Traits come as checkboxes, the first ones
// ticked, since a challenge keeps two. A closed fold of challenge details (the
// pool form's) opens to show what was filled in.
//
// It never overwrites what the GM typed: a text field is filled only while
// it's empty or still holds what this put there. Type and dice are settings,
// so they're always set. Fields fire input and change, so herb state (the pool
// form's dice) and the redrawn selects follow.
export default class extends Controller {
  static targets = ["monster", "role", "tier", "traits", "checks", "name", "kind", "size", "trait", "move", "details"]
  static values = { url: String }

  connect() {
    this.filled = new Map()
  }

  async pick() {
    const key = this.monsterTarget.value
    this.monster = null
    if (!key) return this.fillFromRole()

    const response = await fetch(this.urlValue.replace("__key__", encodeURIComponent(key)), { headers: { Accept: "application/json" } })
    if (!response.ok || this.monsterTarget.value !== key) return
    this.monster = await response.json()

    if (this.hasRoleTarget) this.put(this.roleTarget, this.monster.role, { always: true })
    if (this.hasNameTarget) this.put(this.nameTarget, this.monster.name)
    this.fill(this.monster.moves, this.monster.traits.map((trait, index) => ({ value: trait, label: trait, checked: index < this.traitTargets.length })))
  }

  // A role on its own builds the foe; beside a monster it's only saved.
  roleChanged() {
    if (!this.monster) this.fillFromRole()
  }

  fillFromRole() {
    const role = this.hasRoleTarget ? this.roleTarget.selectedOptions[0] : null
    if (!role?.value) return this.clearTraits()

    const strengths = JSON.parse(role.dataset.strengths)
    const traits = strengths.map((strength) => ({ value: this.capitalize(strength), label: this.capitalize(strength), checked: true }))
    traits.push({ value: this.capitalize(role.dataset.weakness), label: `${this.capitalize(role.dataset.weakness)} (its weakness)`, checked: false })
    this.fill(JSON.parse(role.dataset.moves), traits)
  }

  fill(moves, traits) {
    if (this.hasDetailsTarget) this.detailsTarget.open = true
    if (this.hasKindTarget) this.put(this.kindTarget, "task", { always: true })
    this.tier()
    this.moveTargets.forEach((input, index) => this.put(input, moves[index] || ""))
    this.drawTraits(traits)
  }

  tier() {
    const dice = this.tierTarget.selectedOptions[0]?.dataset.dice
    const building = this.monster || (this.hasRoleTarget && this.roleTarget.value)
    if (building && dice && this.hasSizeTarget) this.put(this.sizeTarget, dice, { always: true })
  }

  traitsChanged() {
    const boxes = [...this.checksTarget.querySelectorAll("input")]
    const chosen = boxes.filter((box) => box.checked)
    boxes.forEach((box) => { box.disabled = !box.checked && chosen.length >= this.traitTargets.length })
    this.traitTargets.forEach((input, index) => this.put(input, chosen[index]?.value || ""))
  }

  drawTraits(traits) {
    this.checksTarget.replaceChildren()
    traits.forEach(({ value, label, checked }) => {
      const check = document.createElement("label")
      check.className = "check"
      const box = document.createElement("input")
      box.type = "checkbox"
      box.value = value
      box.checked = checked
      box.dataset.action = "change->bestiary-picker#traitsChanged"
      check.append(box, " ", label)
      this.checksTarget.append(check)
    })
    this.traitsTarget.hidden = traits.length === 0
    this.traitsChanged()
  }

  clearTraits() {
    this.checksTarget.replaceChildren()
    this.traitsTarget.hidden = true
  }

  capitalize(text) {
    return text.charAt(0).toUpperCase() + text.slice(1)
  }

  put(field, value, { always = false } = {}) {
    if (!always && field.value !== "" && field.value !== this.filled.get(field)) return

    field.value = value
    this.filled.set(field, value)
    field.dispatchEvent(new Event("input", { bubbles: true }))
    field.dispatchEvent(new Event("change", { bubbles: true }))
  }
}
