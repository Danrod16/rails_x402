# frozen_string_literal: true

require "json"

module RailsX402
  class Middleware
    def initialize(app)
      @app = app
    end

    def call(env)
      request = Rack::Request.new(env)

      # Check if payment is required for this request
      return payment_required_response if payment_required?(request)

      @app.call(env)
    end

    private

    def payment_required?(request)
      # Placeholder logic - implement your own payment verification
      # For example, check for valid payment token in headers
      payment_token = request.env["HTTP_X_PAYMENT_TOKEN"]
      payment_token.nil? || payment_token.empty?
    end

    def payment_required_response
      config = RailsX402.configuration

      response_body = {
        error: "Payment Required",
        message: "This resource requires payment to access",
        payment_details: {
          network: config.network,
          asset: config.asset,
          wallet_address: config.wallet_address,
          price: {
            amount: config.price_cents,
            currency: config.price_currency
          },
          facilitator_url: config.facilitator_url
        }
      }

      [
        402,
        {
          "Content-Type" => "application/json",
          "X-Payment-Network" => config.network.to_s,
          "X-Payment-Asset" => config.asset.to_s
        },
        [JSON.generate(response_body)]
      ]
    end
  end
end
