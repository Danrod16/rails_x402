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
      config.network = "testnet"
      config.asset = "ethereum"
      config.wallet_address = "0x1234567890abcdef1234567890abcdef12345678"
      config.price_cents = 250
      config.price_currency = "USD"
      config.facilitator_url = "https://payment.example.com"
    end
  end

  describe "Rack app integration" do
    context "when no payment token is provided" do
      it "returns HTTP 402 with JSON payment details" do
        get "/"

        expect(last_response.status).to eq(402)
        expect(last_response.content_type).to eq("application/json")

        json_body = JSON.parse(last_response.body)

        expect(json_body).to include(
          "error" => "Payment Required",
          "message" => "This resource requires payment to access",
          "payment_details" => a_hash_including(
            "network" => "testnet",
            "asset" => "ethereum",
            "wallet_address" => "0x1234567890abcdef1234567890abcdef12345678",
            "price" => {
              "amount" => 250,
              "currency" => "USD"
            },
            "facilitator_url" => "https://payment.example.com"
          )
        )

        expect(last_response.headers["X-Payment-Network"]).to eq("testnet")
        expect(last_response.headers["X-Payment-Asset"]).to eq("ethereum")
      end
    end

    context "when valid payment token is provided" do
      it "allows the request to proceed" do
        header "X-Payment-Token", "valid_token_123"
        get "/"

        expect(last_response.status).to eq(200)
        expect(last_response.body).to eq("Hello World")
      end
    end

    context "when empty payment token is provided" do
      it "returns HTTP 402" do
        header "X-Payment-Token", ""
        get "/"

        expect(last_response.status).to eq(402)
        expect(last_response.content_type).to eq("application/json")
      end
    end
  end

  describe "#call" do
    context "with different HTTP methods" do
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
    end
  end
end
