# Completa un PublicationCandidate con la revista, el DOI y el PDF abierto
# (ver PublicationCandidate#enrich!). Si no se puede, el candidato queda
# pendiente sin esos datos y se completan a mano al aprobar.
class EnrichCandidateJob < ApplicationJob
  queue_as :default

  # De a uno, y con una pausa entre trabajo y trabajo: la primera corrida
  # encuentra más de cien artículos, y son tres o cuatro pedidos por cada uno a
  # sitios que no son nuestros.
  limits_concurrency key: "publication-enrichment", to: 1, duration: 15.minutes
  PAUSE = Rails.env.test? ? 0 : 1 # segundos

  retry_on Bicyt::Error, ConicetDigital::Error, Crossref::Error, wait: 30.minutes, attempts: 3 do |job, error|
    job.arguments.first.update_columns(enrich_error: error.message.truncate(250))
  end
  discard_on ActiveJob::DeserializationError # lo borraron mientras esperaba

  def perform(candidate)
    return unless candidate.pending?

    candidate.enrich!
    sleep PAUSE
  rescue Bicyt::ParseError => error
    candidate.update_columns(enrich_error: error.message.truncate(250))
  end
end
