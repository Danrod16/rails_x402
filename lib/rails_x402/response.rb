# frozen_string_literal: true

require "securerandom"
require "time"

module RailsX402
  module Response
    # Generate an x402 protocol-compliant 402 Payment Required JSON response
    #
    # @param request [Rack::Request] The incoming request
    # @param price_cents [Integer, nil] Override price (uses config if nil)
    # @param currency [String, nil] Override currency (uses config if nil)
    # @return [Hash] x402-compliant JSON body
    #
    # @example
    #   Response.payment_required_json(request, price_cents: 50, currency: "USD")
    def self.payment_required_json(request, price_cents: nil, currency: nil)
      config = RailsX402.configuration

      effective_price = price_cents || config.price_cents
      effective_currency = currency || config.price_currency

      # Calculate atomic units for the payment
      amount_atomic = Money.atomic_units_for(
        asset: config.asset,
        price_cents: effective_price,
        price_currency: effective_currency
      )

      # Generate nonce for replay protection
      nonce = SecureRandom.hex(16)

      # Set expiration time (10 minutes from now)
      expires_at = (Time.now + (10 * 60)).utc.iso8601

      # Build x402 protocol v1 compliant response
      {
        x402Version: 1,
        accepts: [
          {
            scheme: "exact",
            network: config.network,
            resource: request.path,
            description: "Access requires payment",
            payTo: config.wallet_address,
            asset: config.asset,
            maxAmountRequired: amount_atomic.to_s,
            nonce: nonce,
            expiresAt: expires_at
          }
        ]
      }
    end

    # Generate response headers for x402 protocol
    #
    # @return [Hash] Headers to include in 402 response
    def self.payment_required_headers
      config = RailsX402.configuration

      {
        "Content-Type" => "application/json",
        "X-Payment-Network" => config.network.to_s,
        "X-Payment-Asset" => config.asset.to_s
      }
    end
  end
end

