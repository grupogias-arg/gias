ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "net/http"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    # Reemplaza un método de clase mientras corre el bloque. Minitest 6 ya no
    # trae `stub`, y alcanza con esto para no salir a internet (Crossref).
    def stubbing(object, method_name, implementation)
      original = object.method(method_name)
      object.define_singleton_method(method_name, &implementation)
      yield
    ensure
      object.define_singleton_method(method_name, original)
    end

    # Varios stubbing anidados: { [ Bicyt, :article ] => ->(id) { … }, … }
    def stubbing_all(stubs, &block)
      return yield if stubs.empty?

      (object, method_name), implementation = stubs.first
      stubbing(object, method_name, implementation) { stubbing_all(stubs.drop(1).to_h, &block) }
    end

    # Una respuesta HTTP armada a mano, para stubbing(PoliteHttp, :get, …).
    def fake_response(body, status: 200)
      klass = Net::HTTPResponse::CODE_TO_OBJ.fetch(status.to_s)
      klass.new("1.1", status.to_s, "").tap do |response|
        response.instance_variable_set(:@body, body)
        response.instance_variable_set(:@read, true)
      end
    end
  end
end

class ActionDispatch::IntegrationTest
  def sign_in
    User.create!(name: "Prueba", email_address: "prueba@example.com", password: "secreto-123")
    post admin_session_path, params: { email_address: "prueba@example.com", password: "secreto-123" }
  end
end
