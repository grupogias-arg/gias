require "net/http"

# Cliente de BICYT (bicyt.conicet.gov.ar), el perfil público del SIGEVA de
# cada investigador de CONICET. No es una API documentada: se lee el HTML que
# arma la ficha (CLAUDE.md, "Sincronización automática").
#
#   Bicyt.articles(21413)
#   # => [{ bicyt_id: 13210460, title: "A new endemic genus…", authors: "Beratz M.J., Ferretti N.E., …",
#   #       year: 2026, month: 4, publisher: "Publications Scientifiques Du Museum",
#   #       handle: "11336/292737" }, …]
#
#   Bicyt.article(13210460)
#   # => { journal: "Zoosystema", authors: "…", handle: "11336/292737" }
#
# Solo artículos: los trabajos en congresos, tesis y capítulos no van al
# listado de Publicaciones del sitio.
#
# Errores: Bicyt::Error si BICYT no responde (el job reintenta) y
# Bicyt::ParseError si respondió algo que no se sabe leer (cambió el HTML:
# hay que mirar el parser, reintentar no sirve).
class Bicyt
  class Error < StandardError; end
  class ParseError < Error; end

  BASE_URL = "https://bicyt.conicet.gov.ar/fichas".freeze

  class << self
    def profile_url(bicyt_id) = "#{BASE_URL}/persona/#{bicyt_id}"
    def article_url(production_id) = "#{BASE_URL}/produccion/#{production_id}"

    def articles(bicyt_id)
      html = request { PoliteHttp.post("#{BASE_URL}/persona/cargarListado", form: { id: bicyt_id, coleccion: "produccion" }, error: Error) }
      parse_list(html)
    end

    def article(production_id)
      html = request { PoliteHttp.get(article_url(production_id), error: Error) }
      parse_article(html)
    end

    # "FERRETTI, NELSON EDGARDO" => "Ferretti N.E.", como el resto del sitio y
    # como arma Crossref. Sin coma ("Pérez-Miles Fernando") se deja tal cual.
    def format_author(name)
      family, given = name.to_s.squish.delete_suffix(".").split(/\s*,\s*/, 2)
      return if family.blank?
      return Titlecase.from_caps(family) if given.blank?

      initials = given.split(/[\s.]+/).compact_blank.map { "#{it[0].upcase}." }.join
      "#{Titlecase.from_caps(family)} #{initials}"
    end

    private
      def request
        response = yield
        raise Error, "BICYT respondió #{response.code}" unless response.is_a?(Net::HTTPSuccess)

        response.body.force_encoding(Encoding::UTF_8)
      end

      # El listado viene de dos formas según cuántos trabajos tenga la persona:
      # con muchos, un JSON adentro de `cargarListadoBackgroundAJAX(...)`; con
      # pocos, tarjetas HTML. Se leen las dos y se juntan por ID de producción.
      def parse_list(html)
        doc = Nokogiri::HTML(html)
        container = doc.at_css("#container-processable-articles")
        json = embedded_articles(html)

        if container.nil? && json.nil?
          raise ParseError, "BICYT no devolvió la sección de artículos: probablemente cambió el formato de la ficha"
        end

        (Array(json).map { from_json(it) } + cards(container)).uniq { it[:bicyt_id] }
      end

      def embedded_articles(html)
        html.scan(/cargarListadoBackgroundAJAX\((.*)\)\s*;?\s*$/).each do |(args)|
          config, items = JSON.parse("[#{args}]")
          return items if config["coleccion"] == "articulos"
        end
        nil
      rescue JSON::ParserError => error
        raise ParseError, "No se pudo leer el JSON de artículos de BICYT: #{error.message}"
      end

      def from_json(item)
        {
          bicyt_id: item["id"].to_s.delete_prefix("produccion").then { Integer(it) },
          title: item["titulo"].to_s.squish,
          authors: Array(item["autores"]).filter_map { format_author(json_author_name(it)) }.join(", ").presence,
          year: item["anio_publicacion"].presence&.to_i,
          month: item["mes_publicacion"].presence&.to_i,
          publisher: Titlecase.from_caps(item["editorial"].to_s.squish).presence,
          handle: item["handle_repositorio"].presence
        }
      rescue ArgumentError, TypeError
        raise ParseError, "ID de producción inesperado en BICYT: #{item["id"].inspect}"
      end

      # Los integrantes de CONICET vienen con nombre y apellido separados; el
      # resto, en un solo campo "Apellido, Nombre".
      def json_author_name(author)
        author["nombreYApellidoDesagregado"].presence || [ author["apellido"], author["nombre"] ].compact.join(", ")
      end

      def cards(container)
        return [] unless container

        container.css(".card-body").filter_map do |card|
          link = card.at_css("a.link-title[href*='/fichas/produccion/']")
          next unless link

          {
            bicyt_id: link["href"][%r{/produccion/(\d+)}, 1].to_i,
            title: link.text.squish,
            authors: card.css("a.link-person").filter_map { format_author(it.text) }.join(", ").presence,
            year: card.at_css(".bottom-container-entidad")&.text.to_s[/\b(19|20)\d{2}\b/]&.to_i,
            month: nil,
            publisher: Titlecase.from_caps(card.at_css(".card-category-text-italic")&.text.to_s.squish).presence,
            handle: nil
          }
        end
      end

      # La ficha de un trabajo: la revista (que el listado no trae), la lista
      # completa de autores y el handle de CONICET Digital.
      def parse_article(html)
        doc = Nokogiri::HTML(html)
        raise ParseError, "La ficha del trabajo no tiene título: cambió el formato de BICYT" unless doc.at_css(".main-title")

        {
          journal: Titlecase.from_caps(section(doc, "Revista")&.at_css(".font-italic")&.text.to_s.squish.delete_suffix(",")).presence,
          authors: section(doc, "Autoría")&.css(".bubble-type-short-info > span")
                     &.filter_map { format_author(it.text) unless it.text.strip == ";" }&.join(", ").presence,
          handle: doc.at_css("a[href*='hdl.handle.net/']")&.[]("href")&.then { it[%r{hdl\.handle\.net/(\d+/\d+)}, 1] }
        }
      end

      def section(doc, title)
        doc.css(".section-container-group").find do |group|
          group.at_css(".section-title-container > span")&.text&.squish == title
        end
      end
  end
end
