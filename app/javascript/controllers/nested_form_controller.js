import { Controller } from "@hotwired/stimulus"

// Filas que se agregan y se sacan dentro de un formulario (los lugares extra
// de una campaña). La fila nueva sale de un <template> con NEW_RECORD en los
// nombres de los campos, que se reemplaza por un número único para que Rails
// las reciba como registros distintos.
export default class extends Controller {
  static targets = [ "template", "list" ]

  add() {
    const html = this.templateTarget.innerHTML.replace(/NEW_RECORD/g, Date.now().toString())
    this.listTarget.insertAdjacentHTML("beforeend", html)
  }

  // Una fila ya guardada se marca para borrar (_destroy) y se esconde; una
  // nueva directamente se quita.
  remove(event) {
    const row = event.target.closest("[data-nested-form-row]")
    const destroy = row.querySelector("input[name*='_destroy']")

    if (destroy) {
      destroy.value = "1"
      row.hidden = true
    } else {
      row.remove()
    }
  }
}
