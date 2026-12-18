import { Controller } from "@hotwired/stimulus"

// POSTs the guesser's dropdown pick as it happens, so every other
// player can watch the guess take shape live. Submitting the form is
// still what commits the picks.
export default class extends Controller {
  static values = { url: String }

  change(event) {
    const select = event.target
    const [, answerId] = select.name.match(/assignments\[(\d+)\]/) || []
    // csrf_meta_tags renders nothing when forgery protection is off
    // (the test environment), so the header is optional.
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
    fetch(this.urlValue, {
      method: "post",
      headers: {
        "content-type": "application/json",
        ...(csrfToken && { "x-csrf-token": csrfToken }),
      },
      body: JSON.stringify({ answer_id: answerId, player_id: select.value }),
    })
  }
}