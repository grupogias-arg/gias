require "test_helper"

# Revisar lo que encontró la sincronización con BICYT: aprobar, completar,
# descartar y recuperar.
class AdminPublicationCandidatesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in
    @complete = PublicationCandidate.create!(bicyt_id: 1, title: "Completa", year: 2026, journal: "Zoosystema",
                                             doi: "10.1234/completa", pdf_url: "https://ri.conicet.gov.ar/pdf", enriched_at: Time.current)
    @no_doi = PublicationCandidate.create!(bicyt_id: 2, title: "Sin DOI", year: 2025, journal: "Arachnology", enriched_at: Time.current)
  end

  test "el listado muestra qué falta y el aviso aparece en Publicaciones" do
    get admin_publication_candidates_path
    assert_response :success
    assert_select "li#publication_candidate_#{@no_doi.id}", text: /Falta: DOI/

    get admin_publications_path
    assert_select "a[href=?]", admin_publication_candidates_path
    assert_match "2", css_select("strong").text
  end

  test "aprobar una completa la publica, con el PDF de CONICET" do
    post approve_admin_publication_candidate_path(@complete)

    assert_redirected_to admin_publication_candidates_path
    publication = Publication.find_by!(doi: "10.1234/completa")
    assert publication.from_bicyt?
    assert @complete.reload.approved?

    get publications_path
    assert_select "a[href='https://ri.conicet.gov.ar/pdf']"
  end

  test "aprobar una incompleta abre el formulario lleno para completarla" do
    post approve_admin_publication_candidate_path(@no_doi)
    assert_redirected_to new_admin_publication_path(candidato: @no_doi.id)

    follow_redirect!
    assert_select "textarea[name='publication[title]']", text: "Sin DOI"
    assert_select "input[name=candidato][value=?]", @no_doi.id.to_s

    post admin_publications_path, params: { candidato: @no_doi.id,
                                            publication: { kind: "cientifica", title: "Sin DOI", year: 2025, journal: "Arachnology", doi: "https://doi.org/10.1234/a-mano" } }

    assert_redirected_to admin_publication_candidates_path
    assert_equal @no_doi.reload.publication, Publication.find_by!(doi: "10.1234/a-mano")
    assert_equal 2, @no_doi.publication.bicyt_id
  end

  test "aprobar las completas de una vez deja las incompletas" do
    post approve_complete_admin_publication_candidates_path

    assert @complete.reload.approved?
    assert @no_doi.reload.pending?
  end

  test "aprobar las completas vincula las que ya estaban por DOI y lo dice" do
    Publication.create!(title: "Completa", doi: "10.1234/completa", bicyt_id: 99, source: "bicyt")

    assert_no_difference "Publication.count" do
      post approve_complete_admin_publication_candidates_path
    end
    assert @complete.reload.approved?
    follow_redirect!
    assert_match "Se agregaron 0 publicaciones. Otra ya estaba", response.body
  end

  test "avisa antes de aprobar cuáles son repetidas y cuáles se están completando" do
    Publication.create!(title: "Completa", doi: "10.1234/completa", bicyt_id: 99, source: "bicyt")
    PublicationCandidate.create!(bicyt_id: 3, title: "Sin completar todavía", year: 2026)

    get admin_publication_candidates_path

    assert_select "li#publication_candidate_#{@complete.id}", text: /Repetida/
    assert_select "li#publication_candidate_#{@complete.id} button", text: "Vincular"
    assert_select "[data-controller=auto-refresh]", text: /faltan 1 de 3/
  end

  test "descartar y volver a proponer" do
    patch dismiss_admin_publication_candidate_path(@no_doi)
    assert @no_doi.reload.dismissed?

    patch restore_admin_publication_candidate_path(@no_doi)
    assert @no_doi.reload.pending?
  end

  test "el botón encola la búsqueda" do
    assert_enqueued_with(job: SyncPublicationsJob) do
      post sync_admin_publication_candidates_path
    end
    assert_redirected_to admin_publication_candidates_path
  end

  test "avisa si hace más de 18 días que no anda" do
    SyncRun.create!(status: "failed", started_at: 20.days.ago, finished_at: 20.days.ago, error: "Ferretti: BICYT respondió 403")

    get admin_publication_candidates_path
    assert_select "p.text-vino", text: /más de 18 días/
    assert_match "BICYT respondió 403", response.body
  end
end
