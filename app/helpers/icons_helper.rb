# Íconos de línea para correo, Instagram y teléfono (pedido del grupo: "algo
# más visual", arriba a la derecha y en contacto). SVG en línea, con el color
# del texto (currentColor), así toman el color del contexto. Los trazos son
# los de Lucide (licencia ISC).
module IconsHelper
  ICONS = {
    mail: '<rect width="20" height="16" x="2" y="4" rx="2"/><path d="m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7"/>',
    instagram: '<rect width="20" height="20" x="2" y="2" rx="5" ry="5"/><path d="M16 11.37A4 4 0 1 1 12.63 8 4 4 0 0 1 16 11.37z"/><line x1="17.5" x2="17.51" y1="6.5" y2="6.5"/>',
    phone: '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72 12.84 12.84 0 0 0 .7 2.81 2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45 12.84 12.84 0 0 0 2.81.7A2 2 0 0 1 22 16.92z"/>'
  }.freeze

  def icon(name, css_class: "size-5")
    tag.svg(ICONS.fetch(name).html_safe,
            xmlns: "http://www.w3.org/2000/svg", viewBox: "0 0 24 24", fill: "none",
            stroke: "currentColor", "stroke-width": 1.6, "stroke-linecap": "round",
            "stroke-linejoin": "round", class: css_class, "aria-hidden": true)
  end

  # Correo, Instagram y teléfono del grupo (config/site.yml), como íconos.
  # Solo los que estén cargados. El mailto y el tel no abren pestaña nueva
  # (CLAUDE.md); Instagram sí, como todo link de contenido.
  def contact_links
    site = Rails.application.config.site
    links = []
    links << [ :mail, t("contacto.email"), "mailto:#{site[:email]}", {} ] if site[:email]
    links << [ :instagram, t("contacto.instagram"), site[:instagram], new_tab ] if site[:instagram]
    links << [ :phone, t("contacto.telefono"), "tel:#{site[:phone].delete('^+0-9')}", {} ] if site[:phone]
    links
  end

  def contact_icons(css_class: nil, icon_class: "size-5")
    tag.div(class: [ "flex items-center gap-1", css_class ]) do
      safe_join(contact_links.map { |name, label, url, extra|
        link_to url, title: label, "aria-label": label,
                     class: "inline-flex size-9 items-center justify-center rounded-[2px] transition-colors hover:bg-accent hover:text-paper",
                     **extra do
          icon(name, css_class: icon_class)
        end
      })
    end
  end
end
