# frozen_string_literal: true

RSpec.describe RailsX402::Configuration do
  let(:config) { described_class.new }

  describe "#initialize" do
    it "sets default values" do
      expect(config.network).to eq("base-mainnet")
      expect(config.asset).to eq("USDC")
      expect(config.price_cents).to eq(5)
      expect(config.price_currency).to eq("USD")
    end

    it "reads from environment variables" do
      ENV["X402_WALLET"] = "0xtest"
      ENV["X402_FACILITATOR_URL"] = "http://facilitator.test"
      ENV["X402_SIGNING_PUBLIC_KEY"] = "pubkey123"

      config = described_class.new

      expect(config.wallet_address).to eq("0xtest")
      expect(config.facilitator_url).to eq("http://facilitator.test")
      expect(config.signing_public_key).to eq("pubkey123")

      ENV.delete("X402_WALLET")
      ENV.delete("X402_FACILITATOR_URL")
      ENV.delete("X402_SIGNING_PUBLIC_KEY")
    end
  end

  describe "#validate!" do
    context "when configuration is valid" do
      before do
        config.wallet_address = "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh"
        config.price_cents = 500
        config.price_currency = "USD"
      end

      it "does not raise an error" do
        expect { config.validate! }.not_to raise_error
      end
    end

    context "when wallet_address is missing" do
      before do
        config.wallet_address = nil
        config.price_cents = 500
        config.price_currency = "USD"
      end

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(RailsX402::ConfigurationError, /wallet_address is required/)
      end
    end

    context "when price_cents is invalid" do
      before do
        config.wallet_address = "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh"
        config.price_cents = 0
        config.price_currency = "USD"
      end

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(RailsX402::ConfigurationError, /price_cents must be positive/)
      end
    end

    context "when price_currency is missing" do
      before do
        config.wallet_address = "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh"
        config.price_cents = 500
        config.price_currency = nil
      end

      it "raises ConfigurationError" do
        expect { config.validate! }.to raise_error(RailsX402::ConfigurationError, /price_currency is required/)
      end
    end
  end
end
