# frozen_string_literal: true

require "json"

module RailsX402
  class Middleware
    def initialize(app)
      @app = app
      @verifier = Verifier.for_config(RailsX402.configuration)
    end

    def call(env)
      request = Rack::Request.new(env)

      # Check if payment header is present
      payment_header = request.env["HTTP_X_PAYMENT"]

      return payment_required_response(request) if payment_header.nil? || payment_header.empty?

      # Verify the payment
      return payment_required_response(request) unless verify_payment(request, payment_header)

      # Payment verified, pass through to the app
      @app.call(env)
    end

    private

    def verify_payment(request, payment_header)
      config = RailsX402.configuration

      # Calculate atomic units for verification
      amount_atomic = Money.atomic_units_for(
        asset: config.asset,
        price_cents: config.price_cents,
        price_currency: config.price_currency
      )

      @verifier.verify(
        payment_header: payment_header,
        resource: request.path,
        amount_atomic: amount_atomic,
        asset: config.asset,
        network: config.network
      )
    end

    def payment_required_response(request)
      json_body = Response.payment_required_json(request)
      headers = Response.payment_required_headers

      [
        402,
        headers,
        [JSON.generate(json_body)]
      ]
    end
  end
end
