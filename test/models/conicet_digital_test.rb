require "test_helper"

class ConicetDigitalTest < ActiveSupport::TestCase
  test "DOI, acceso abierto, revista y PDF desde la API de DSpace" do
    item = with_responses { ConicetDigital.item("11336/292737") }

    assert_equal "10.5252/zoosystema2026v48a9", item[:doi]
    assert item[:open_access]
    assert_equal "Zoosystema", item[:journal]
    assert_equal "https://ri.conicet.gov.ar/server/api/core/bitstreams/b814851e-9e33-4c2a-8977-cdf04595245a/content", item[:pdf_url]
  end

  test "sin openAccess no se enlaza el PDF" do
    json = JSON.parse(file_fixture("bicyt/conicet_digital_item.json").read)
    json["metadata"]["dc.rights"] = [ { "value" => "info:eu-repo/semantics/restrictedAccess" } ]

    item = with_responses(item: json.to_json) { ConicetDigital.item("11336/292737") }

    assert_not item[:open_access]
    assert_nil item[:pdf_url]
    assert_equal "10.5252/zoosystema2026v48a9", item[:doi]
  end

  private
    def with_responses(item: file_fixture("bicyt/conicet_digital_item.json").read, &block)
      bundles = file_fixture("bicyt/conicet_digital_bundles.json").read
      ok_bundles, ok_item = fake_response(bundles), fake_response(item)
      fake = ->(url, **) { url.include?("/bundles") ? ok_bundles : ok_item }
      stubbing(PoliteHttp, :get, fake, &block)
    end
end
