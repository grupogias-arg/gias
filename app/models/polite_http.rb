require "net/http"

# Pedidos HTTP a los servicios de afuera (Crossref, BICYT, CONICET Digital),
# identificados como el bot del sitio con el mail del grupo. Así es como pasan
# el firewall de BICYT: al user-agent por defecto de curl le devuelve 403, y la
# regla es no disfrazarse de navegador (CLAUDE.md).
#
#   PoliteHttp.get("https://…", error: Bicyt::Error)
#   PoliteHttp.post("https://…", form: { id: 1 }, error: Bicyt::Error)
#
# Los errores de red se levantan como `error`, para que cada cliente los
# convierta en su propio tipo y el job decida si reintenta.
module PoliteHttp
  extend self

  TIMEOUT = 15 # segundos; el botón de Crossref pasa uno más corto
  MAX_REDIRECTS = 3

  def get(url, error:, timeout: TIMEOUT, accept: nil)
    request(URI(url), error:, timeout:) { |uri| Net::HTTP::Get.new(uri, headers(accept)) }
  end

  def post(url, form:, error:, timeout: TIMEOUT)
    request(URI(url), error:, timeout:, follow: false) do |uri|
      Net::HTTP::Post.new(uri, headers(nil)).tap { it.set_form_data(form) }
    end
  end

  def user_agent
    mail = Rails.application.config.site[:email]
    # "mailto:" es la forma que pide Crossref para su "polite pool".
    [ "GIAS-sitio/1.0 (+https://gias.com.ar", ("; mailto:#{mail}" if mail), ")" ].join
  end

  private
    def headers(accept)
      { "User-Agent" => user_agent, "Accept" => accept }.compact
    end

    def request(uri, error:, timeout:, follow: true, redirects: 0, &build)
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                                 open_timeout: timeout, read_timeout: timeout) do |http|
        http.request(build.call(uri))
      end

      if follow && response.is_a?(Net::HTTPRedirection) && redirects < MAX_REDIRECTS
        request(URI.join(uri, response["location"]), error:, timeout:, redirects: redirects + 1, &build)
      else
        response
      end
    rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, OpenSSL::SSL::SSLError => e
      raise error, "No se pudo conectar con #{uri.host}: #{e.message}"
    end
end
