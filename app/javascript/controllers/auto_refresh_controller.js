import { Controller } from "@hotwired/stimulus"

// Recarga la página cada tanto mientras hay algo trabajando en segundo plano
// (los candidatos de publicaciones que se están completando). Con
// turbo_refreshes_with morph, el refresco no mueve el scroll.
export default class extends Controller {
  static values = { seconds: { type: Number, default: 15 } }

  connect() {
    this.timer = setInterval(() => {
      if (document.visibilityState === "visible") Turbo.visit(window.location.href, { action: "replace" })
    }, this.secondsValue * 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }
}
