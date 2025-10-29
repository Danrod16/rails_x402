# frozen_string_literal: true

RSpec.describe RailsX402 do
  it "has a version number" do
    expect(RailsX402::VERSION).not_to be_nil
  end

  describe ".configure" do
    it "yields configuration" do
      described_class.configure do |config|
        config.network = "testnet"
        config.wallet_address = "test_wallet_123"
      end

      expect(described_class.configuration.network).to eq("testnet")
      expect(described_class.configuration.wallet_address).to eq("test_wallet_123")
    end
  end

  describe ".reset_configuration!" do
    it "resets to default configuration" do
      described_class.configure do |config|
        config.network = "testnet"
      end

      described_class.reset_configuration!

      expect(described_class.configuration.network).to eq("base-mainnet")
    end
  end
end
