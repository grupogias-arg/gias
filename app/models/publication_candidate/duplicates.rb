# Para avisar en el panel, antes de aprobar, qué candidatos son el mismo
# artículo (mismo DOI) que algo que ya está en el sitio o que otro candidato de
# la lista. Pasa con los artículos en coautoría que en BICYT figuran con otro
# ID de producción en la ficha de cada autor.
class PublicationCandidate::Duplicates
  def initialize(pending)
    dois = pending.filter_map { it.doi&.downcase }.uniq
    @published = Publication.where("LOWER(doi) IN (?)", dois).index_by { it.doi.downcase }

    # La primera de cada DOI (en el orden de la lista) es "la original".
    @first = {}
    pending.each { |candidate| @first[candidate.doi.downcase] ||= candidate if candidate.doi.present? }
  end

  # La Publication que ya está en el sitio con el mismo DOI.
  def published(candidate) = candidate.doi.present? ? @published[candidate.doi.downcase] : nil

  # El candidato anterior de la lista con el mismo DOI, si este es una copia.
  def copy_of(candidate)
    return if candidate.doi.blank? || published(candidate)

    first = @first[candidate.doi.downcase]
    first unless first == candidate
  end

  def duplicate?(candidate) = published(candidate).present? || copy_of(candidate).present?
end
