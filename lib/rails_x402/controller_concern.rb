# frozen_string_literal: true

require "active_support/concern"

module RailsX402
  module ControllerConcern
    extend ActiveSupport::Concern

    included do
      before_action :require_x402_payment, if: :x402_protected_action?
    end

    class_methods do
      # Mark specific controller actions as requiring x402 payment
      #
      # @param actions [Array<Symbol>] The action names to protect
      # @param price_cents [Integer, nil] Override price for these actions
      # @param currency [String, nil] Override currency for these actions
      #
      # @example
      #   requires_x402_payment_for :show, :index, price_cents: 50, currency: "USD"
      def requires_x402_payment_for(*actions, price_cents: nil, currency: nil)
        @x402_protected_actions = actions.map(&:to_sym)
        @x402_price_cents = price_cents
        @x402_currency = currency
      end

      def x402_protected_actions
        @x402_protected_actions || []
      end

      def x402_price_cents
        @x402_price_cents
      end

      def x402_currency
        @x402_currency
      end
    end

    private

    def x402_protected_action?
      self.class.x402_protected_actions.include?(action_name.to_sym)
    end

    def require_x402_payment
      payment_header = request.headers["X-PAYMENT"]

      if x402_payment_verified?(payment_header)
        # Payment verified, allow access
        return
      end

      # Payment required - render 402 response
      render json: x402_payment_required_json, status: 402
    end

    def x402_payment_verified?(payment_header)
      return false if payment_header.nil? || payment_header.empty?

      config = RailsX402.configuration
      verifier = Verifier.for_config(config)

      # Use controller-specific pricing if set
      price_cents = self.class.x402_price_cents || config.price_cents
      currency = self.class.x402_currency || config.price_currency

      amount_atomic = Money.atomic_units_for(
        asset: config.asset,
        price_cents: price_cents,
        price_currency: currency
      )

      verifier.verify(
        payment_header: payment_header,
        resource: request.path,
        amount_atomic: amount_atomic,
        asset: config.asset,
        network: config.network
      )
    end

    def x402_payment_required_json
      RailsX402.configuration

      # Use controller-specific pricing if set
      price_cents = self.class.x402_price_cents
      currency = self.class.x402_currency

      # Create a mock request object for Response module
      request_path = request.path
      mock_request = Object.new
      mock_request.define_singleton_method(:path) { request_path }

      Response.payment_required_json(mock_request, price_cents: price_cents, currency: currency)
    end
  end
end
