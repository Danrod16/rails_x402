# frozen_string_literal: true

RSpec.describe RailsX402::Response do
  let(:request) { instance_double(Rack::Request, path: "/premium/content") }

  before do
    RailsX402.configure do |config|
      config.network = "base-mainnet"
      config.asset = "USDC"
      config.wallet_address = "0x1234567890abcdef1234567890abcdef12345678"
      config.price_cents = 500
      config.price_currency = "USD"
    end
  end

  describe ".payment_required_json" do
    it "generates x402-compliant JSON structure" do
      json = described_class.payment_required_json(request)

      expect(json[:x402Version]).to eq(1)
      expect(json[:accepts]).to be_an(Array)
      expect(json[:accepts].length).to eq(1)
    end

    it "includes correct payment details" do
      json = described_class.payment_required_json(request)
      accept = json[:accepts][0]

      expect(accept[:scheme]).to eq("exact")
      expect(accept[:network]).to eq("base-mainnet")
      expect(accept[:resource]).to eq("/premium/content")
      expect(accept[:description]).to eq("Access requires payment")
      expect(accept[:payTo]).to eq("0x1234567890abcdef1234567890abcdef12345678")
      expect(accept[:asset]).to eq("USDC")
    end

    it "calculates atomic units correctly" do
      json = described_class.payment_required_json(request)
      accept = json[:accepts][0]

      # 500 cents = $5.00 = 5_000_000 USDC atomic units (6 decimals)
      expect(accept[:maxAmountRequired]).to eq("5000000")
    end

    it "includes nonce for replay protection" do
      json = described_class.payment_required_json(request)
      accept = json[:accepts][0]

      expect(accept[:nonce]).to be_a(String)
      expect(accept[:nonce].length).to eq(32) # 16 bytes hex = 32 chars
    end

    it "includes expiresAt timestamp" do
      json = described_class.payment_required_json(request)
      accept = json[:accepts][0]

      expect(accept[:expiresAt]).to be_a(String)
      expect { Time.iso8601(accept[:expiresAt]) }.not_to raise_error
    end

    it "sets expiration approximately 10 minutes in future" do
      json = described_class.payment_required_json(request)
      accept = json[:accepts][0]

      expires_at = Time.iso8601(accept[:expiresAt])
      now = Time.now.utc

      # Should be between 9 and 11 minutes in future (allowing for test execution time)
      expect(expires_at).to be_between(now + (9 * 60), now + (11 * 60))
    end

    context "with custom price override" do
      it "uses the overridden price_cents" do
        json = described_class.payment_required_json(request, price_cents: 100, currency: "USD")
        accept = json[:accepts][0]

        # 100 cents = $1.00 = 1_000_000 USDC atomic units
        expect(accept[:maxAmountRequired]).to eq("1000000")
      end
    end

    context "with different assets" do
      it "calculates DAI with 18 decimals" do
        RailsX402.configure do |config|
          config.asset = "DAI"
          config.price_cents = 500
        end

        json = described_class.payment_required_json(request)
        accept = json[:accepts][0]

        # $5.00 = 5 * 10^18 DAI atomic units
        expect(accept[:maxAmountRequired]).to eq("5000000000000000000")
        expect(accept[:asset]).to eq("DAI")
      end
    end
  end

  describe ".payment_required_headers" do
    it "returns correct headers" do
      headers = described_class.payment_required_headers

      expect(headers["Content-Type"]).to eq("application/json")
      expect(headers["X-Payment-Network"]).to eq("base-mainnet")
      expect(headers["X-Payment-Asset"]).to eq("USDC")
    end
  end
end

