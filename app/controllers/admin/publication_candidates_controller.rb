# Publicaciones que la sincronización encontró en BICYT. El job propone, una
# persona aprueba (CLAUDE.md): acá se aprueban o se descartan.
class Admin::PublicationCandidatesController < Admin::BaseController
  before_action :set_candidate, only: %i[approve dismiss restore]

  def index
    @pending = PublicationCandidate.pending.newest_first.includes(:member)
    @dismissed = PublicationCandidate.dismissed.newest_first
    @last_run = SyncRun.last_run
    @last_success = SyncRun.last_success
    @unsynced_members = Member.ordered.where(bicyt_id: nil)
  end

  # Botón "Buscar publicaciones nuevas ahora": encola la misma corrida de los días 1 y 15.
  def sync
    SyncPublicationsJob.perform_later
    redirect_to admin_publication_candidates_path,
                notice: "Se está buscando en CONICET. Tarda unos minutos: volvé a esta página en un rato para ver lo nuevo."
  end

  # Si le falta algo (el DOI, casi siempre), abre el formulario de publicación
  # con lo que hay, para completarlo a mano.
  def approve
    publication = @candidate.approve

    if publication.persisted?
      redirect_to admin_publication_candidates_path, notice: "Se agregó «#{publication.title}» a Publicaciones."
    else
      redirect_to new_admin_publication_path(candidato: @candidate.id),
                  alert: "Antes de aprobarla falta completar: #{publication.errors.full_messages.to_sentence.downcase}."
    end
  end

  # Las que tienen DOI, revista y año, de una vez. Pensado para la primera
  # corrida, que encuentra más de cien.
  def approve_complete
    approved = PublicationCandidate.pending.select(&:complete?).count { it.approve.persisted? }
    redirect_to admin_publication_candidates_path,
                notice: "Se #{approved == 1 ? "agregó 1 publicación" : "agregaron #{approved} publicaciones"}."
  end

  def dismiss
    @candidate.dismissed!
    redirect_to admin_publication_candidates_path,
                notice: "Se descartó «#{@candidate.title}». No se va a volver a proponer; si fue un error, está abajo, en «Descartadas»."
  end

  def restore
    @candidate.pending!
    redirect_to admin_publication_candidates_path, notice: "«#{@candidate.title}» volvió a la lista para revisar."
  end

  private
    def set_candidate
      @candidate = PublicationCandidate.find(params[:id])
    end
end
