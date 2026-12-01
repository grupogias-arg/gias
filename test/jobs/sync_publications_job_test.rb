require "test_helper"

class SyncPublicationsJobTest < ActiveJob::TestCase
  setup do
    @ferretti = Member.create!(name: "Ferretti", conicet_url: "https://bicyt.conicet.gov.ar/fichas/persona/21413")
    @millenpeier = Member.create!(name: "Millenpeier", conicet_url: "https://bicyt.conicet.gov.ar/fichas/persona/477881")
    Member.create!(name: "Sin ficha")
  end

  test "el bicyt_id sale del link a la ficha" do
    assert_equal 21413, @ferretti.bicyt_id
    assert_nil Member.find_by(name: "Sin ficha").bicyt_id
  end

  test "propone lo nuevo una sola vez, aunque esté en dos fichas, y lo manda a completar" do
    works = { 21413 => [ article(1), article(2) ], 477881 => [ article(2), article(3) ] }

    assert_enqueued_jobs 3, only: EnrichCandidateJob do
      run_with(works)
    end

    assert_equal [ 1, 2, 3 ], PublicationCandidate.order(:bicyt_id).pluck(:bicyt_id)
    run = SyncRun.last
    assert run.succeeded?
    assert_equal 3, run.found_count
    assert_equal({ @ferretti.id.to_s => 2, @millenpeier.id.to_s => 2 }, run.counts)
  end

  test "lo conocido no se vuelve a proponer: ni lo descartado ni lo aprobado" do
    PublicationCandidate.create!(bicyt_id: 1, title: "Descartado", status: "dismissed")
    Publication.create!(title: "Ya está", doi: "10.1234/ya", bicyt_id: 2)

    run_with({ 21413 => [ article(1), article(2), article(3) ], 477881 => [] })

    assert_equal [ 1, 3 ], PublicationCandidate.order(:bicyt_id).pluck(:bicyt_id)
    assert_equal 1, SyncRun.last.found_count
  end

  test "si alguien que tenía trabajos vuelve con 0, es un error y no se toca nada" do
    SyncRun.create!(status: "succeeded", started_at: 1.week.ago, finished_at: 1.week.ago,
                    counts: { @ferretti.id.to_s => 107 })

    run_with({ 21413 => [], 477881 => [ article(3) ] })

    run = SyncRun.last
    assert run.failed?
    assert_match "Ferretti: BICYT devolvió 0", run.error
    assert_equal 107, run.counts[@ferretti.id.to_s] # se conserva la referencia
    assert_equal [ 3 ], PublicationCandidate.pluck(:bicyt_id) # los demás siguen
  end

  test "si BICYT no responde, la corrida queda fallida y se reintenta" do
    assert_enqueued_with(job: SyncPublicationsJob) do
      run_with({ 477881 => [] }, failing: 21413)
    end

    assert SyncRun.last.failed?
    assert_not SyncRun.stale? # recién empezó a fallar: todavía no hay aviso

    travel 19.days
    assert SyncRun.stale?
  end

  private
    def article(id) = { bicyt_id: id, title: "Trabajo #{id}", authors: nil, year: 2026, month: nil, publisher: nil, handle: nil }

    def run_with(works, failing: nil)
      fetch = lambda do |bicyt_id|
        raise Bicyt::Error, "BICYT respondió 503" if bicyt_id == failing
        works.fetch(bicyt_id)
      end
      stubbing(Bicyt, :articles, fetch) { SyncPublicationsJob.perform_now }
    end
end
