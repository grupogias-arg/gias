import { Controller } from "@hotwired/stimulus"
import L from "leaflet"

// Mapa de campañas con Leaflet + OpenStreetMap.
//
// El pedido del grupo era que el mapa "te desplace a la campaña" sin salir de
// la página: cada punto está enlazado a la tarjeta de su campaña. Una campaña
// que recorrió varias provincias tiene varios puntos, todos a la misma ficha.
//
// Si la tarjeta no está en la página (la home muestra solo las últimas), el
// punto abre la página de campañas en esa ficha, en pestaña nueva como el
// resto de los links de contenido.
//
// El de campañas se instancia solo en escritorio: en celular va oculto
// (CLAUDE.md). El de contacto baja `min-width` a 0 y se ve en todos lados.
export default class extends Controller {
  static values = {
    points: Array,
    minWidth: { type: Number, default: 1024 },
    // Tope de acercamiento al encuadrar: con dos puntos en la misma ciudad
    // (contacto), sin tope el mapa se acerca hasta mostrar una cuadra.
    maxZoom: { type: Number, default: 18 }
  }

  connect() {
    if (window.innerWidth < this.minWidthValue) return
    if (this.pointsValue.length === 0) return

    this.map = L.map(this.element, { scrollWheelZoom: false })

    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 18,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
    }).addTo(this.map)

    // Círculo en vez del pin por defecto: así el mapa no depende de las
    // imágenes de Leaflet y sigue la paleta (pizarra de borde, ocre de
    // relleno). Los colores salen de los tokens, no se repiten acá.
    const styles = getComputedStyle(document.documentElement)
    const style = {
      radius: 8,
      color: styles.getPropertyValue("--color-structure").trim(),
      weight: 2,
      fillColor: styles.getPropertyValue("--color-ocre").trim(),
      fillOpacity: 0.85
    }

    const markers = this.pointsValue.map((point) => {
      const marker = L.circleMarker([ point.lat, point.lng ], style).addTo(this.map)

      marker.bindTooltip(this.label(point), { direction: "top", offset: [ 0, -6 ] })
      marker.on("click", () => this.go(point))

      return marker
    })

    this.map.fitBounds(L.featureGroup(markers).getBounds(), { padding: [ 32, 32 ], maxZoom: this.maxZoomValue })
  }

  disconnect() {
    if (this.map) this.map.remove()
  }

  go(point) {
    const target = point.anchor && document.getElementById(point.anchor)

    if (target) {
      target.scrollIntoView({ behavior: "smooth", block: "start" })
    } else if (point.url) {
      window.open(point.url, "_blank", "noopener")
    }
  }

  // Texto armado con nodos, no con HTML: los nombres vienen del panel.
  label(point) {
    const box = document.createElement("span")
    const name = document.createElement("strong")
    name.textContent = point.name
    box.append(name)

    if (point.place) {
      box.append(document.createElement("br"), point.place)
    }

    return box
  }
}
