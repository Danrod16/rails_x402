# frozen_string_literal: true

module RailsX402
  class Configuration
    attr_accessor :network,
                  :asset,
                  :wallet_address,
                  :price_cents,
                  :price_currency,
                  :facilitator_url,
                  :signing_public_key

    def initialize
      @network = "base-mainnet"
      @asset = "USDC"
      @wallet_address = ENV.fetch("X402_WALLET", nil)
      @price_cents = 5
      @price_currency = "USD"
      @facilitator_url = ENV.fetch("X402_FACILITATOR_URL", nil)
      @signing_public_key = ENV.fetch("X402_SIGNING_PUBLIC_KEY", nil)
    end

    def validate!
      errors = []
      errors << "wallet_address is required" if wallet_address.nil? || wallet_address.empty?
      errors << "price_cents must be positive" if price_cents.nil? || price_cents <= 0
      errors << "price_currency is required" if price_currency.nil? || price_currency.empty?

      raise ConfigurationError, errors.join(", ") unless errors.empty?
    end
  end

  class ConfigurationError < StandardError; end
end
