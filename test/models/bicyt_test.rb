require "test_helper"

# El parser de BICYT contra respuestas reales guardadas (diciembre de 2026),
# sin salir a internet. Si CONICET cambia el HTML, estos fixtures son la
# referencia de cómo era.
class BicytTest < ActiveSupport::TestCase
  test "listado largo: JSON embebido, sin repetidos" do
    articles = Bicyt.send(:parse_list, fixture("listado_json.html"))

    assert_equal [ 13263900, 13210460 ], articles.map { it[:bicyt_id] }
    article = articles.last
    assert_equal "A new endemic genus of tarantula (Theraphosidae, Ischnocolinae) from southern Peru", article[:title]
    assert_equal "Beratz M.J., Ferretti N.E., Chaparro J.C., Ochoa J.A., Allen J.P., West R.C.", article[:authors]
    assert_equal 2026, article[:year]
    assert_equal 4, article[:month]
    assert_equal "11336/292737", article[:handle]
    assert_equal "Publications Scientifiques du Museum", article[:publisher]
  end

  test "listado corto: tarjetas HTML, solo artículos" do
    articles = Bicyt.send(:parse_list, fixture("listado_tarjetas.html"))

    # Millenpeier: 4 artículos; el congreso y la tesis quedan afuera.
    assert_equal [ 12487972, 12245902, 12041949, 11897565 ], articles.map { it[:bicyt_id] }
    assert_equal "Millenpeier M.I., Ferretti N.E.", articles.first[:authors]
    assert_equal 2025, articles.first[:year]
  end

  test "un listado que no se sabe leer es un error, no una lista vacía" do
    assert_raises(Bicyt::ParseError) { Bicyt.send(:parse_list, "<html><body>Mantenimiento</body></html>") }
  end

  test "ficha del trabajo: revista, autores completos y handle" do
    article = Bicyt.send(:parse_article, fixture("produccion.html"))

    assert_equal "Zoosystema", article[:journal]
    assert_equal "Beratz M.J., Ferretti N.E., Chaparro J.C., Ochoa J.A., Allen J.P., West R.C.", article[:authors]
    assert_equal "11336/292737", article[:handle]
  end

  test "nombres y mayúsculas" do
    assert_equal "Ferretti N.E.", Bicyt.format_author("FERRETTI, NELSON EDGARDO")
    assert_equal "Cabral M.E.", Bicyt.format_author("Cabral, M. E.")
    assert_equal "de Villalobos A.E.", Bicyt.format_author("de Villalobos, Ana Elena")
    assert_equal "Pérez-Miles Fernando", Bicyt.format_author("Pérez-Miles Fernando")
    assert_equal "Journal of Arachnology", Titlecase.from_caps("JOURNAL OF ARACHNOLOGY")
    assert_equal "Taylor & Francis Ltd", Titlecase.from_caps("Taylor & Francis Ltd")
  end

  private
    def fixture(name) = file_fixture("bicyt/#{name}").read
end
