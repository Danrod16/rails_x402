# frozen_string_literal: true

require "webmock/rspec"

RSpec.describe RailsX402::Verifier do
  describe ".for_config" do
    it "returns Test verifier when no facilitator_url" do
      config = RailsX402::Configuration.new
      config.facilitator_url = nil

      verifier = described_class.for_config(config)
      expect(verifier).to be_a(RailsX402::Verifier::Test)
    end

    it "returns Facilitator verifier when facilitator_url is set" do
      config = RailsX402::Configuration.new
      config.facilitator_url = "http://facilitator.test"

      verifier = described_class.for_config(config)
      expect(verifier).to be_a(RailsX402::Verifier::Facilitator)
    end
  end

  describe RailsX402::Verifier::Test do
    subject(:verifier) { described_class.new }

    describe "#verify" do
      it "returns true for TEST_OK payment header" do
        result = verifier.verify(
          payment_header: "TEST_OK",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be true
      end

      it "returns false for any other payment header" do
        result = verifier.verify(
          payment_header: "INVALID",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end

      it "returns false for nil payment header" do
        result = verifier.verify(
          payment_header: nil,
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end
    end
  end

  describe RailsX402::Verifier::Facilitator do
    subject(:verifier) { described_class.new(facilitator_url) }

    let(:facilitator_url) { "http://facilitator.test" }

    describe "#initialize" do
      it "raises error without facilitator_url" do
        expect { described_class.new(nil) }.to raise_error(ArgumentError, "facilitator_url is required")
      end

      it "raises error with empty facilitator_url" do
        expect { described_class.new("") }.to raise_error(ArgumentError, "facilitator_url is required")
      end
    end

    describe "#verify" do
      it "returns true for TEST_OK without hitting facilitator" do
        result = verifier.verify(
          payment_header: "TEST_OK",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be true
      end

      it "posts to facilitator and returns true when verified" do
        stub_request(:post, "#{facilitator_url}/verify")
          .with(
            body: hash_including(
              "payment_header" => "SIG_abc123",
              "resource" => "/premium",
              "amount_atomic" => "5000000",
              "asset" => "USDC",
              "network" => "base-mainnet"
            ),
            headers: { "Content-Type" => "application/json" }
          )
          .to_return(status: 200, body: { verified: true, tx: "0xTEST" }.to_json)

        result = verifier.verify(
          payment_header: "SIG_abc123",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet",
          nonce: "nonce123",
          expires_at: "2025-01-01T00:00:00Z"
        )

        expect(result).to be true
      end

      it "returns false when facilitator returns verified: false" do
        stub_request(:post, "#{facilitator_url}/verify")
          .to_return(status: 200, body: { verified: false }.to_json)

        result = verifier.verify(
          payment_header: "INVALID",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end

      it "returns false when facilitator returns non-200 status" do
        stub_request(:post, "#{facilitator_url}/verify")
          .to_return(status: 500, body: "Internal Server Error")

        result = verifier.verify(
          payment_header: "SIG_abc123",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end

      it "returns false when facilitator times out" do
        stub_request(:post, "#{facilitator_url}/verify").to_timeout

        result = verifier.verify(
          payment_header: "SIG_abc123",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end

      it "returns false when network error occurs" do
        stub_request(:post, "#{facilitator_url}/verify").to_raise(SocketError)

        result = verifier.verify(
          payment_header: "SIG_abc123",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end
    end
  end

  describe RailsX402::Verifier::Null do
    subject(:verifier) { described_class.new }

    describe "#verify" do
      it "always returns false" do
        result = verifier.verify(
          payment_header: "TEST_OK",
          resource: "/premium",
          amount_atomic: 5_000_000,
          asset: "USDC",
          network: "base-mainnet"
        )

        expect(result).to be false
      end
    end
  end
end
