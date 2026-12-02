require "test_helper"

class PublicationCandidateTest < ActiveSupport::TestCase
  setup do
    @candidate = PublicationCandidate.create!(bicyt_id: 13210460, title: "A new endemic genus of tarantula",
                                              authors: "Beratz M.J.", year: 2026, publisher: "Publications Scientifiques du Museum")
  end

  test "completa revista, DOI y PDF abierto" do
    enrich(@candidate)

    assert_equal "Zoosystema", @candidate.journal
    assert_equal "10.5252/zoosystema2026v48a9", @candidate.doi
    assert_equal "https://ri.conicet.gov.ar/pdf", @candidate.pdf_url
    assert_equal "Beratz M.J., Ferretti N.E.", @candidate.authors # los de Crossref
    assert @candidate.enriched?
    assert @candidate.complete?
  end

  test "un título en mayúsculas se reemplaza por el de Crossref, si coincide" do
    @candidate.update!(title: "COURTSHIP OF GRAMMOSTOLA SCHULZEI")
    stubbing_all(
      [ Bicyt, :article ] => ->(_id) { { journal: nil, authors: nil, handle: nil } },
      [ Crossref, :search ] => ->(**) { { doi: "10.1234/x", title: "Courtship of Grammostola schulzei", authors: nil } }
    ) { @candidate.enrich! }

    assert_equal "Courtship of Grammostola schulzei", @candidate.title
  end

  test "sin handle busca el DOI en Crossref por título" do
    searched = nil
    enrich(@candidate, article: { journal: "ZOOSYSTEMA", authors: nil, handle: nil },
                       search: ->(title:, year:) { searched = [ title, year ]; { doi: "10.1234/buscado", authors: nil } })

    assert_equal [ "A new endemic genus of tarantula", 2026 ], searched
    assert_equal "10.1234/buscado", @candidate.doi
  end

  test "si ya estaba cargada a mano con el mismo DOI, la vincula en vez de proponerla" do
    manual = Publication.create!(title: "Cargada a mano", doi: "10.5252/ZOOSYSTEMA2026v48a9")

    enrich(@candidate)

    assert @candidate.approved?
    assert_equal manual, @candidate.publication
    assert_equal 13210460, manual.reload.bicyt_id
  end

  test "aprobar crea la publicación atada a BICYT" do
    @candidate.update!(doi: "10.1234/aprobado", journal: "Zoosystema", pdf_url: "https://ri.conicet.gov.ar/pdf")

    publication = @candidate.approve

    assert publication.persisted?
    assert publication.from_bicyt?
    assert_equal [ 13210460, "10.1234/aprobado", "https://ri.conicet.gov.ar/pdf" ], [ publication.bicyt_id, publication.doi, publication.pdf_url ]
    assert @candidate.reload.approved?
  end

  test "si otro coautor ya la aprobó con otro ID de BICYT, aprobar la vincula sin duplicar" do
    first = Publication.create!(title: "A new endemic genus of tarantula", doi: "10.1234/coautoria", bicyt_id: 999, source: "bicyt")
    @candidate.update!(doi: "10.1234/COAUTORIA", journal: "Zoosystema")

    assert_no_difference "Publication.count" do
      assert_equal first, @candidate.approve
    end
    assert @candidate.reload.approved?
    assert_equal first, @candidate.publication
  end

  test "al aprobar, las otras copias pendientes con el mismo DOI se vinculan solas" do
    @candidate.update!(doi: "10.1234/copia", journal: "Zoosystema")
    copy = PublicationCandidate.create!(bicyt_id: 555, title: "A new endemic genus of tarantula", year: 2026,
                                        journal: "Zoosystema", doi: "10.1234/COPIA")

    publication = assert_difference("Publication.count", 1) { @candidate.approve }

    assert copy.reload.approved?
    assert_equal publication, copy.publication
  end

  test "sin DOI no se aprueba" do
    publication = @candidate.approve

    assert_not publication.persisted?
    assert @candidate.reload.pending?
  end

  private
    def enrich(candidate, article: { journal: "ZOOSYSTEMA", authors: "Beratz M.J., Ferretti N.E.", handle: "11336/292737" },
               search: ->(**) { nil })
      stubbing_all(
        [ Bicyt, :article ] => ->(_id) { article },
        [ ConicetDigital, :item ] => ->(_handle) { { doi: "10.5252/zoosystema2026v48a9", journal: "Zoosystema", open_access: true, pdf_url: "https://ri.conicet.gov.ar/pdf" } },
        [ Crossref, :work ] => ->(doi) { { doi:, authors: "Beratz M.J., Ferretti N.E.", journal: "Zoosystema", year: 2026 } },
        [ Crossref, :search ] => search
      ) { candidate.enrich! }
    end
end
