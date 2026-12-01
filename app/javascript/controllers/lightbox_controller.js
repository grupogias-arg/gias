import { Controller } from "@hotwired/stimulus"

// Foto en grande al tocarla (pedido del grupo para las campañas: "que haga un
// zoom para apreciar mejor"). Un solo <dialog> para todo el sitio, en el
// layout; cada foto es un botón que le pasa su versión grande.
//
// El <dialog> nativo ya resuelve Esc, el foco y el fondo inerte. Tocar en
// cualquier lado lo cierra: no hay nada más adentro con qué interactuar.
export default class extends Controller {
  static targets = [ "dialog", "image" ]

  open({ params: { src, alt } }) {
    // Se vacía antes, para que no aparezca un instante la foto anterior.
    this.imageTarget.removeAttribute("src")
    this.imageTarget.alt = alt || ""
    this.imageTarget.src = src
    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }
}
