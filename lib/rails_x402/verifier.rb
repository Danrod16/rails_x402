# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module RailsX402
  module Verifier
    # Base verifier class - defines the interface
    class Base
      # Verify a payment header
      #
      # @param payment_header [String] The X-PAYMENT header value
      # @param resource [String] The request path/resource
      # @param amount_atomic [Integer] The payment amount in atomic units
      # @param asset [String] The cryptocurrency asset
      # @param network [String] The blockchain network
      # @param nonce [String] Random nonce for replay protection
      # @param expires_at [String] ISO8601 expiration timestamp
      # @return [Boolean] true if payment is verified
      def verify(payment_header:, resource:, amount_atomic:, asset:, network:, nonce: nil, expires_at: nil)
        raise NotImplementedError, "Subclasses must implement #verify"
      end
    end

    # Test verifier - accepts "TEST_OK" for development/testing
    class Test < Base
      def verify(payment_header:, **_args)
        payment_header == "TEST_OK"
      end
    end

    # Facilitator verifier - POST to external facilitator service
    class Facilitator < Base
      def initialize(facilitator_url)
        @facilitator_url = facilitator_url
        raise ArgumentError, "facilitator_url is required" if @facilitator_url.nil? || @facilitator_url.empty?
      end

      def verify(payment_header:, resource:, amount_atomic:, asset:, network:, nonce: nil, expires_at: nil)
        # Fall back to TEST_OK for development convenience
        return true if payment_header == "TEST_OK"

        uri = URI.parse("#{@facilitator_url}/verify")
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = uri.scheme == "https"
        http.open_timeout = 5
        http.read_timeout = 5

        request = Net::HTTP::Post.new(uri.path, { "Content-Type" => "application/json" })
        request.body = JSON.generate({
                                       payment_header: payment_header,
                                       resource: resource,
                                       amount_atomic: amount_atomic.to_s,
                                       asset: asset,
                                       network: network,
                                       nonce: nonce,
                                       expires_at: expires_at
                                     })

        response = http.request(request)
        return false unless response.code == "200"

        result = JSON.parse(response.body)
        result["verified"] == true
      rescue StandardError => e
        # Log error in production
        warn "RailsX402::Verifier::Facilitator error: #{e.message}"
        false
      end
    end

    # Null verifier - always denies payment (for testing 402 responses)
    class Null < Base
      def verify(payment_header:, **_args)
        false
      end
    end

    # Factory method to get appropriate verifier
    def self.for_config(config = RailsX402.configuration)
      if config.facilitator_url && !config.facilitator_url.empty?
        Facilitator.new(config.facilitator_url)
      else
        Test.new
      end
    end
  end
end
