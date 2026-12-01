# Busca artículos nuevos en la ficha de BICYT de cada integrante y los deja
# como PublicationCandidate pendientes para que alguien los apruebe en el panel
# (CLAUDE.md, "Sincronización automática"). Corre los días 1 y 15 de cada
# mes a las 4 (config/recurring.yml) y con el botón "Buscar publicaciones nuevas ahora".
#
# Solo agrega, nunca borra: lo que ya no aparece en BICYT se queda en el sitio.
# Compara por ID de producción de BICYT, así que la corrida siguiente encuentra
# lo que se haya perdido en una que falló.
#
# Los integrantes se recorren en la misma corrida (son 7 pedidos) para que
# quede una sola fila en sync_runs con el resultado de todos. El
# enriquecimiento, que es un pedido por trabajo, va aparte en EnrichCandidateJob.
class SyncPublicationsJob < ApplicationJob
  queue_as :default

  # Dos clics seguidos en el botón no lanzan dos corridas.
  limits_concurrency key: "sync-publications", on_conflict: :discard, duration: 1.hour

  # Si BICYT no respondió para alguien, se reintenta más tarde. Si respondió
  # algo que no se sabe leer (ParseError), reintentar no sirve: queda la corrida
  # fallida y el panel avisa.
  class Incomplete < StandardError; end
  retry_on Incomplete, wait: 1.hour, attempts: 3

  def perform
    run = SyncRun.create!(started_at: Time.current)
    previous_counts = SyncRun.last_success&.counts || {}
    errors = []
    transient = false

    Member.synced.ordered.each do |member|
      articles = Bicyt.articles(member.bicyt_id)
      check_not_emptied!(member, articles, previous_counts)

      run.counts[member.id.to_s] = articles.size
      run.found_count += import(member, articles)
    rescue Bicyt::Error => error
      transient ||= !error.is_a?(Bicyt::ParseError)
      errors << "#{member.name}: #{error.message}"
      # No perder la referencia para la próxima comparación.
      run.counts[member.id.to_s] = previous_counts[member.id.to_s] if previous_counts.key?(member.id.to_s)
    end

    retry_unenriched
    run.update!(status: errors.empty? ? "succeeded" : "failed", error: errors.join("\n").presence, finished_at: Time.current)
    raise Incomplete, errors.join("; ") if transient
  end

  private
    def check_not_emptied!(member, articles, previous_counts)
      return unless articles.empty? && previous_counts[member.id.to_s].to_i.positive?

      raise Bicyt::ParseError, "BICYT devolvió 0 artículos y antes tenía #{previous_counts[member.id.to_s]}: probablemente cambió el formato de la ficha"
    end

    # Los artículos en coautoría aparecen en la ficha de cada autor con el mismo
    # ID: el candidato queda a nombre del primero que lo encontró.
    def import(member, articles)
      known = PublicationCandidate.where(bicyt_id: articles.map { it[:bicyt_id] }).pluck(:bicyt_id) +
              Publication.where(bicyt_id: articles.map { it[:bicyt_id] }).pluck(:bicyt_id)

      articles.reject { known.include?(it[:bicyt_id]) }.count do |article|
        candidate = PublicationCandidate.create!(article.merge(member:))
        EnrichCandidateJob.perform_later(candidate)
      end
    end

    # Los que quedaron sin completar porque falló la red en una corrida anterior.
    def retry_unenriched
      PublicationCandidate.pending.where(enriched_at: nil).where(created_at: ...1.hour.ago).find_each do |candidate|
        EnrichCandidateJob.perform_later(candidate)
      end
    end
end
