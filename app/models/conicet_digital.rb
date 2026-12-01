require "net/http"

# Cliente de CONICET Digital (ri.conicet.gov.ar), el repositorio institucional.
# De ahí sale el DOI de la mayoría de los artículos que BICYT trae con handle, y
# el PDF cuando el registro es de acceso abierto.
#
#   ConicetDigital.item("11336/292737")
#   # => { doi: "10.5252/zoosystema2026v48a9", open_access: true, journal: "Zoosystema",
#   #      pdf_url: "https://ri.conicet.gov.ar/server/api/core/bitstreams/…/content" }
#
# En 2026 el repositorio pasó a DSpace 7: la página del ítem es una aplicación
# de JavaScript sin los metadatos en el HTML, así que se usa la API REST que
# esa misma aplicación consume (/server/api). El OAI-PMH va atrasado (CLAUDE.md).
#
# Devuelve nil si el handle no existe. Si no responde, ConicetDigital::Error.
class ConicetDigital
  class Error < StandardError; end

  BASE_URL = "https://ri.conicet.gov.ar".freeze
  API_URL = "#{BASE_URL}/server/api".freeze
  OPEN_ACCESS = "info:eu-repo/semantics/openAccess".freeze

  class << self
    def handle_url(handle) = "#{BASE_URL}/handle/#{handle}"

    def item(handle)
      response = get("#{API_URL}/pid/find?id=hdl:#{handle}")
      return if response.is_a?(Net::HTTPNotFound)

      item = parse_json(response)
      metadata = item.fetch("metadata", {})
      open_access = values(metadata, "dc.rights").include?(OPEN_ACCESS)

      {
        doi: doi(metadata),
        open_access:,
        journal: values(metadata, "dc.journal.title").first,
        # El PDF se enlaza solo si el registro dice openAccess: los demás
        # también muestran un PDF, pero probablemente restringido (CLAUDE.md).
        pdf_url: (pdf_url(item) if open_access)
      }
    end

    private
      def get(url)
        response = PoliteHttp.get(url, error: Error, accept: "application/json")
        return response if response.is_a?(Net::HTTPSuccess) || response.is_a?(Net::HTTPNotFound)

        raise Error, "CONICET Digital respondió #{response.code}"
      end

      def parse_json(response)
        JSON.parse(response.body)
      rescue JSON::ParserError => error
        raise Error, "Respuesta inesperada de CONICET Digital: #{error.message}"
      end

      def values(metadata, key) = Array(metadata[key]).map { it["value"].to_s.strip }.compact_blank

      # "info:eu-repo/semantics/altIdentifier/doi/http://dx.doi.org/10.5252/…"
      def doi(metadata)
        values(metadata, "dc.relation.alternativeid").filter_map { it[%r{/doi/(?:https?://(?:dx\.)?doi\.org/)?(10\.\d{4,9}/\S+)\z}i, 1] }.first ||
          values(metadata, "dc.identifier.doi").first&.then { it[%r{(10\.\d{4,9}/\S+)\z}, 1] }
      end

      # El PDF publicado está en el bundle ORIGINAL. Los otros bundles traen
      # los XML del depósito, miniaturas y la copia que subió el autor.
      def pdf_url(item)
        bundles_url = item.dig("_links", "bundles", "href") or return
        bundles = parse_json(get("#{bundles_url}?embed=bitstreams")).dig("_embedded", "bundles").to_a
        original = bundles.find { it["name"] == "ORIGINAL" } or return

        pdf = original.dig("_embedded", "bitstreams", "_embedded", "bitstreams").to_a.find { it["name"].to_s.downcase.end_with?(".pdf") }
        pdf&.dig("_links", "content", "href")
      end
  end
end
