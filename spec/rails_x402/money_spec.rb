# frozen_string_literal: true

RSpec.describe RailsX402::Money do
  describe ".atomic_units_for" do
    context "with USDC (6 decimals)" do
      it "converts $1.00 to 1,000,000 atomic units" do
        result = described_class.atomic_units_for(asset: "USDC", price_cents: 100, price_currency: "USD")
        expect(result).to eq(1_000_000)
      end

      it "converts $5.00 to 5,000,000 atomic units" do
        result = described_class.atomic_units_for(asset: "USDC", price_cents: 500, price_currency: "USD")
        expect(result).to eq(5_000_000)
      end

      it "converts $0.05 to 50,000 atomic units" do
        result = described_class.atomic_units_for(asset: "USDC", price_cents: 5, price_currency: "USD")
        expect(result).to eq(50_000)
      end
    end

    context "with USDT (6 decimals)" do
      it "converts $10.00 to 10,000,000 atomic units" do
        result = described_class.atomic_units_for(asset: "USDT", price_cents: 1000, price_currency: "USD")
        expect(result).to eq(10_000_000)
      end
    end

    context "with DAI (18 decimals)" do
      it "converts $5.00 to 5 * 10^18 atomic units" do
        result = described_class.atomic_units_for(asset: "DAI", price_cents: 500, price_currency: "USD")
        expect(result).to eq(5_000_000_000_000_000_000)
      end

      it "converts $1.00 to 1 * 10^18 atomic units" do
        result = described_class.atomic_units_for(asset: "DAI", price_cents: 100, price_currency: "USD")
        expect(result).to eq(1_000_000_000_000_000_000)
      end
    end

    context "with bitcoin (8 decimals)" do
      it "converts $1.00 to 100,000,000 satoshis" do
        result = described_class.atomic_units_for(asset: "bitcoin", price_cents: 100, price_currency: "USD")
        expect(result).to eq(100_000_000)
      end
    end

    context "with ethereum (18 decimals)" do
      it "converts $1.00 to 1 * 10^18 wei" do
        result = described_class.atomic_units_for(asset: "ethereum", price_cents: 100, price_currency: "USD")
        expect(result).to eq(1_000_000_000_000_000_000)
      end
    end

    context "with unknown asset" do
      it "defaults to 6 decimals" do
        result = described_class.atomic_units_for(asset: "UNKNOWN", price_cents: 100, price_currency: "USD")
        expect(result).to eq(1_000_000)
      end
    end

    context "with invalid inputs" do
      it "raises error for nil price_cents" do
        expect do
          described_class.atomic_units_for(asset: "USDC", price_cents: nil, price_currency: "USD")
        end.to raise_error(ArgumentError, "price_cents must be positive")
      end

      it "raises error for zero price_cents" do
        expect do
          described_class.atomic_units_for(asset: "USDC", price_cents: 0, price_currency: "USD")
        end.to raise_error(ArgumentError, "price_cents must be positive")
      end

      it "raises error for negative price_cents" do
        expect do
          described_class.atomic_units_for(asset: "USDC", price_cents: -100, price_currency: "USD")
        end.to raise_error(ArgumentError, "price_cents must be positive")
      end

      it "raises error for nil asset" do
        expect do
          described_class.atomic_units_for(asset: nil, price_cents: 100, price_currency: "USD")
        end.to raise_error(ArgumentError, "asset is required")
      end

      it "raises error for empty asset" do
        expect do
          described_class.atomic_units_for(asset: "", price_cents: 100, price_currency: "USD")
        end.to raise_error(ArgumentError, "asset is required")
      end
    end
  end
end

