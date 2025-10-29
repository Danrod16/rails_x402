# frozen_string_literal: true

module RailsX402
  module Money
    # Map of supported assets to their decimal places
    ASSET_DECIMALS = {
      "USDC" => 6,
      "USDT" => 6,
      "DAI" => 18,
      "bitcoin" => 8,
      "ethereum" => 18
    }.freeze

    # Convert price in cents to atomic units for the given asset
    # @param asset [String] The cryptocurrency asset (e.g., "USDC", "DAI")
    # @param price_cents [Integer] The price in cents (e.g., 500 = $5.00)
    # @param price_currency [String] The fiat currency (currently only USD supported)
    # @return [Integer] The atomic units (e.g., 5_000_000 USDC for $5.00)
    #
    # @example
    #   Money.atomic_units_for(asset: "USDC", price_cents: 500, price_currency: "USD")
    #   # => 5000000 (5.00 * 10^6)
    def self.atomic_units_for(asset:, price_cents:, price_currency: "USD")
      raise ArgumentError, "price_cents must be positive" unless price_cents&.positive?
      raise ArgumentError, "asset is required" if asset.nil? || asset.empty?

      decimals = ASSET_DECIMALS[asset] || 6 # Default to 6 decimals

      # Convert cents to decimal dollars, then to atomic units
      # Example: 500 cents = $5.00 = 5_000_000 USDC atomic units (6 decimals)
      price_decimal = price_cents / 100.0
      (price_decimal * (10**decimals)).to_i
    end
  end
end

