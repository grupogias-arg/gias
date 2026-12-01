require "net/http"

# Cliente de la API pública de Crossref (api.crossref.org). No pide key.
#
# Hoy lo usa el botón "Traer datos" del formulario de publicaciones: se pega un
# DOI y se completan título, autores, año y revista. Más adelante lo reusa la
# sincronización de BICYT para buscar el DOI de los trabajos que no lo traen
# (CLAUDE.md, "Sincronización automática").
#
#   Crossref.work("10.13156/arac.2024.19.7.973")
#   # => { title: "The identity of…", authors: "Nicoletta M., Ferretti N.",
#   #      year: 2024, journal: "Arachnology", doi: "10.13156/arac.2024.19.7.973" }
#
# La sincronización de BICYT usa además la búsqueda por título, para los
# trabajos que no traen DOI:
#
#   Crossref.search(title: "The identity of…", year: 2024)  # => igual que work, o nil
#
# Devuelve nil si el DOI no existe en Crossref. Si Crossref no responde, levanta
# Crossref::Error: quien llama decide si avisa o reintenta.
class Crossref
  class Error < StandardError; end

  BASE_URL = "https://api.crossref.org".freeze
  TIMEOUT = 8 # segundos: es un botón, alguien está esperando

  class << self
    def work(doi)
      response = get("/works/#{ERB::Util.url_encode(doi)}")
      return if response.is_a?(Net::HTTPNotFound)
      raise Error, "Crossref respondió #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      parse(JSON.parse(response.body).fetch("message"))
    rescue JSON::ParserError, KeyError => error
      raise Error, "Respuesta inesperada de Crossref: #{error.message}"
    end

    # Busca por título y año. Solo acepta el primer resultado si el título
    # coincide entero (sin contar mayúsculas, acentos ni puntuación) y el año
    # difiere a lo sumo en uno (online contra impreso): un DOI equivocado es
    # peor que ninguno, porque se publicaría un link a otro paper.
    def search(title:, year: nil)
      query = { "query.bibliographic" => title, "rows" => 3, "select" => "DOI,title,author,issued,published-print,published-online,container-title" }
      response = get("/works?#{URI.encode_www_form(query)}", timeout: PoliteHttp::TIMEOUT)
      raise Error, "Crossref respondió #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).dig("message", "items").to_a.map { parse(it) }.find do |work|
        same_title?(work[:title], title) && (year.nil? || work[:year].nil? || (work[:year] - year).abs <= 1)
      end
    rescue JSON::ParserError => error
      raise Error, "Respuesta inesperada de Crossref: #{error.message}"
    end

    private
      def get(path, timeout: TIMEOUT)
        PoliteHttp.get(BASE_URL + path, error: Error, timeout:, accept: "application/json")
      end

      def same_title?(a, b)
        return false if a.blank? || b.blank?

        comparable(a) == comparable(b)
      end

      def comparable(text) = I18n.transliterate(text).downcase.gsub(/[^a-z0-9]+/, "")

      def parse(message)
        {
          doi: message["DOI"],
          title: clean(Array(message["title"]).first),
          authors: authors(message["author"]),
          year: year(message),
          journal: clean(Array(message["container-title"]).first)
        }
      end

      # Algunas editoriales mandan el título con marcas (<i>, <scp>) y entidades
      # HTML. Se guarda texto plano: la itálica de los taxones la pone sci_text.
      def clean(text)
        return if text.blank?

        CGI.unescapeHTML(ActionController::Base.helpers.strip_tags(text)).squish
      end

      # "Ferretti N., Schwerdt L.", como sugiere la ayuda del formulario.
      # Los autores institucionales vienen con "name" en vez de "family".
      def authors(list)
        names = Array(list).map do |author|
          next clean(author["name"]) if author["family"].blank?

          initials = author["given"].to_s.split(/[\s.]+/).compact_blank.map { |given| "#{given[0]}." }.join
          [ Titlecase.from_caps(clean(author["family"])), initials.presence ].compact.join(" ")
        end

        names.compact_blank.join(", ").presence
      end

      # "issued" es la primera fecha conocida (impresa u online).
      def year(message)
        %w[issued published-print published-online].each do |key|
          year = message.dig(key, "date-parts", 0, 0)
          return year if year
        end
        nil
      end
  end
end
