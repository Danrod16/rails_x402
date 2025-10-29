# frozen_string_literal: true

require "rack/test"
require "json"

RSpec.describe RailsX402::Middleware do
  include Rack::Test::Methods

  let(:inner_app) do
    lambda do |_env|
      [200, { "Content-Type" => "text/plain" }, ["Hello World"]]
    end
  end

  let(:app) { described_class.new(inner_app) }

  before do
    RailsX402.configure do |config|
      config.network = "base-mainnet"
      config.asset = "USDC"
      config.wallet_address = "0x1234567890abcdef1234567890abcdef12345678"
      config.price_cents = 500
      config.price_currency = "USD"
      config.facilitator_url = nil # Use Test verifier
    end
  end

  describe "x402 protocol compliance" do
    context "when no X-PAYMENT header is provided" do
      it "returns HTTP 402 with x402-compliant JSON" do
        get "/premium/content"

        expect(last_response.status).to eq(402)
        expect(last_response.content_type).to eq("application/json")

        json_body = JSON.parse(last_response.body)

        # Check x402 protocol structure
        expect(json_body["x402Version"]).to eq(1)
        expect(json_body["accepts"]).to be_an(Array)
        expect(json_body["accepts"].length).to eq(1)

        accept = json_body["accepts"][0]
        expect(accept["scheme"]).to eq("exact")
        expect(accept["network"]).to eq("base-mainnet")
        expect(accept["resource"]).to eq("/premium/content")
        expect(accept["description"]).to eq("Access requires payment")
        expect(accept["payTo"]).to eq("0x1234567890abcdef1234567890abcdef12345678")
        expect(accept["asset"]).to eq("USDC")

        # Check atomic units calculation
        # 500 cents = $5.00 = 5_000_000 USDC atomic units (6 decimals)
        expect(accept["maxAmountRequired"]).to eq("5000000")

        # Check for nonce and expiry
        expect(accept["nonce"]).to be_a(String)
        expect(accept["nonce"].length).to eq(32)
        expect(accept["expiresAt"]).to be_a(String)

        # Check headers
        expect(last_response.headers["X-Payment-Network"]).to eq("base-mainnet")
        expect(last_response.headers["X-Payment-Asset"]).to eq("USDC")
      end
    end

    context "when empty X-PAYMENT header is provided" do
      it "returns HTTP 402" do
        header "X-PAYMENT", ""
        get "/api/resource"

        expect(last_response.status).to eq(402)
        expect(last_response.content_type).to eq("application/json")

        json_body = JSON.parse(last_response.body)
        expect(json_body["x402Version"]).to eq(1)
      end
    end

    context "when invalid X-PAYMENT header is provided" do
      it "returns HTTP 402" do
        header "X-PAYMENT", "INVALID_TOKEN"
        get "/api/resource"

        expect(last_response.status).to eq(402)

        json_body = JSON.parse(last_response.body)
        expect(json_body["x402Version"]).to eq(1)
        expect(json_body["accepts"][0]["resource"]).to eq("/api/resource")
      end
    end

    context "when valid X-PAYMENT header (TEST_OK) is provided" do
      it "allows the request to proceed" do
        header "X-PAYMENT", "TEST_OK"
        get "/premium/content"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to eq("Hello World")
      end
    end
  end

  describe "atomic units calculation" do
    context "with USDC (6 decimals)" do
      it "correctly converts cents to atomic units" do
        RailsX402.configure do |config|
          config.asset = "USDC"
          config.price_cents = 100 # $1.00
        end

        get "/"
        json_body = JSON.parse(last_response.body)

        # $1.00 = 1_000_000 USDC atomic units
        expect(json_body["accepts"][0]["maxAmountRequired"]).to eq("1000000")
      end
    end

    context "with DAI (18 decimals)" do
      it "correctly converts cents to atomic units" do
        RailsX402.configure do |config|
          config.asset = "DAI"
          config.price_cents = 500 # $5.00
        end

        get "/"
        json_body = JSON.parse(last_response.body)

        # $5.00 = 5_000_000_000_000_000_000 DAI atomic units
        expect(json_body["accepts"][0]["maxAmountRequired"]).to eq("5000000000000000000")
      end
    end
  end

  describe "#call with different HTTP methods" do
    it "handles POST requests" do
      post "/api/resource"
      expect(last_response.status).to eq(402)
    end

    it "handles PUT requests" do
      put "/api/resource/1"
      expect(last_response.status).to eq(402)
    end

    it "handles DELETE requests" do
      delete "/api/resource/1"
      expect(last_response.status).to eq(402)
    end

    it "handles PATCH requests" do
      patch "/api/resource/1"
      expect(last_response.status).to eq(402)
    end
  end
end
