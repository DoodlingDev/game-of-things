import { Controller } from "@hotwired/stimulus"

// Keeps the secret-answer textarea's contents across live board
// replacements: every other player's submit broadcasts a fresh board,
// which would otherwise wipe whatever the player is typing.
export default class extends Controller {
  static values = { key: String }

  connect() {
    const draft = sessionStorage.getItem(this.keyValue)
    if (draft && !this.element.value) this.element.value = draft
  }

  input() {
    if (this.element.value) {
      sessionStorage.setItem(this.keyValue, this.element.value)
    } else {
      sessionStorage.removeItem(this.keyValue)
    }
  }
}