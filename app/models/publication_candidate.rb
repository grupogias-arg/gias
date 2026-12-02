# Un artículo que la sincronización encontró en BICYT y todavía no está en el
# sitio. El job propone, una persona aprueba (CLAUDE.md): aprobar crea la
# Publication; descartar lo deja guardado para no volver a proponerlo.
class PublicationCandidate < ApplicationRecord
  STATUSES = %w[pending approved dismissed].freeze

  enum :status, STATUSES.index_by(&:itself), validate: true

  belongs_to :member, optional: true
  belongs_to :publication, optional: true

  normalizes :doi, with: ->(doi) { Publication.normalize_value_for(:doi, doi) }

  validates :bicyt_id, presence: true, uniqueness: true
  validates :title, presence: true

  scope :newest_first, -> { order(year: :desc, month: :desc, created_at: :desc) }

  # Lo que hay que completar a mano antes de aprobar.
  def missing
    [ ("DOI" if doi.blank?), ("revista" if journal.blank?), ("año" if year.blank?) ].compact
  end

  def complete? = missing.empty?
  def enriched? = enriched_at.present?

  def bicyt_url = Bicyt.article_url(bicyt_id)
  def handle_url = handle.presence && ConicetDigital.handle_url(handle)

  # Completa lo que el listado de BICYT no trae: la revista y los autores
  # completos (ficha del trabajo), el DOI y el PDF abierto (CONICET Digital) y,
  # si sigue sin DOI, una búsqueda en Crossref. Lo de Crossref no pisa lo que
  # ya está, salvo los autores, que vienen mejor armados.
  #
  # Los errores de red se propagan (el job reintenta); lo que se consiguió
  # antes del error queda guardado.
  def enrich!
    article = Bicyt.article(bicyt_id)
    assign_blank(journal: article[:journal], handle: article[:handle])
    self.authors = article[:authors] if article[:authors].present?
    save!

    if handle.present? && (item = ConicetDigital.item(handle))
      assign_blank(doi: item[:doi], pdf_url: item[:pdf_url])
      self.journal = item[:journal] if item[:journal].present? # mejor escrita que la de BICYT
      save!
    end

    work = doi.present? ? Crossref.work(doi) : Crossref.search(title:, year:)
    if work
      assign_blank(doi: work[:doi], journal: work[:journal], year: work[:year])
      self.authors = work[:authors] if work[:authors].present?
      self.title = work[:title] if all_caps?(title) && work[:title].present? && !all_caps?(work[:title])
    end

    self.enriched_at = Time.current
    self.enrich_error = nil
    save!
    link_existing_publication
  end

  # Crea la publicación y marca el candidato como aprobado. Devuelve la
  # Publication; si no es válida (le falta el DOI, por ejemplo) no se guarda, y
  # el panel abre el formulario con lo que hay para completarlo a mano.
  #
  # Si el DOI ya está en el sitio, vincula en vez de crear: un artículo en
  # coautoría a veces figura en la ficha de cada autor con otro ID de
  # producción, y al enriquecerlo la otra copia todavía no estaba aprobada.
  # La Publication devuelta no es nueva (`previously_new_record?` es false).
  # Y al crearla, las otras copias pendientes con el mismo DOI se vinculan solas.
  def approve(publication = nil)
    if publication.nil?
      existing = link_existing_publication
      return existing if existing
      publication = build_publication_from_candidate
    end

    transaction do
      if publication.save
        update!(status: "approved", publication:)
        self.class.same_doi(publication.doi).pending.update_all(status: "approved", publication_id: publication.id)
      end
    end
    publication
  end

  scope :same_doi, ->(doi) { doi.present? ? where("LOWER(doi) = ?", doi.downcase) : none }

  # Sin argumentos, con los datos del candidato. Con los del formulario, esos
  # (la persona pudo corregir algo), pero siempre atada a BICYT.
  def build_publication_from_candidate(attributes = nil)
    attributes ||= { kind: "cientifica", title:, authors:, year:, journal:, doi:, pdf_url: }
    Publication.new(attributes).tap { it.assign_attributes(bicyt_id:, source: "bicyt") }
  end

  private
    # Algunos títulos se cargaron en el SIGEVA todo en mayúsculas. Si Crossref
    # lo tiene bien escrito, se usa ese; pasarlo a minúsculas a mano rompería
    # los nombres científicos.
    def all_caps?(text) = text.present? && text == text.upcase && text.match?(/\p{L}{4}/)

    def assign_blank(values)
      values.each { |attribute, value| self[attribute] = value if self[attribute].blank? && value.present? }
    end

    # Si el artículo ya estaba en el sitio (mismo DOI, cargado a mano o
    # aprobado desde la ficha de otro coautor), no se propone: se vincula, así
    # la próxima corrida lo reconoce por el ID de BICYT. Devuelve la existente.
    def link_existing_publication
      return unless pending? && doi.present?

      existing = Publication.find_by("LOWER(doi) = ?", doi.downcase) or return
      existing.update_columns(bicyt_id:) if existing.bicyt_id.nil? && !Publication.exists?(bicyt_id:)
      update!(status: "approved", publication: existing)
      existing
    end
end
