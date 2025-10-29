# frozen_string_literal: true

require "action_controller"
require "rails_x402/controller_concern"

RSpec.describe RailsX402::ControllerConcern do
  # Mock controller for testing
  class TestController < ActionController::Base
    include RailsX402::ControllerConcern

    requires_x402_payment_for :premium_action, :another_premium, price_cents: 50, currency: "USD"

    def premium_action
      render json: { message: "Premium content!" }
    end

    def another_premium
      render json: { message: "Another premium!" }
    end

    def free_action
      render json: { message: "Free content!" }
    end
  end

  let(:controller) { TestController.new }
  let(:request) { instance_double(ActionDispatch::Request, path: "/premium", headers: headers) }
  let(:headers) { {} }

  before do
    RailsX402.configure do |config|
      config.network = "base-mainnet"
      config.asset = "USDC"
      config.wallet_address = "0x1234567890abcdef1234567890abcdef12345678"
      config.price_cents = 100
      config.price_currency = "USD"
      config.facilitator_url = nil
    end

    allow(controller).to receive(:request).and_return(request)
    allow(controller).to receive(:render)
  end

  describe ".requires_x402_payment_for" do
    it "sets protected actions" do
      expect(TestController.x402_protected_actions).to eq(%i[premium_action another_premium])
    end

    it "sets custom pricing" do
      expect(TestController.x402_price_cents).to eq(50)
      expect(TestController.x402_currency).to eq("USD")
    end
  end

  describe "#require_x402_payment" do
    before do
      allow(controller).to receive(:action_name).and_return(action_name)
    end

    context "when action is protected and no payment header" do
      let(:action_name) { "premium_action" }
      let(:headers) { {} }

      it "renders 402 response" do
        controller.send(:require_x402_payment)

        expect(controller).to have_received(:render).with(
          hash_including(status: 402, json: hash_including(x402Version: 1))
        )
      end
    end

    context "when action is protected and valid payment header" do
      let(:action_name) { "premium_action" }
      let(:headers) { { "X-PAYMENT" => "TEST_OK" } }

      it "allows access without rendering" do
        controller.send(:require_x402_payment)

        expect(controller).not_to have_received(:render)
      end
    end

    context "when action is protected and invalid payment header" do
      let(:action_name) { "premium_action" }
      let(:headers) { { "X-PAYMENT" => "INVALID" } }

      it "renders 402 response" do
        controller.send(:require_x402_payment)

        expect(controller).to have_received(:render).with(
          hash_including(status: 402)
        )
      end
    end
  end

  describe "#x402_protected_action?" do
    it "returns true for protected actions" do
      allow(controller).to receive(:action_name).and_return("premium_action")
      expect(controller.send(:x402_protected_action?)).to be true
    end

    it "returns false for non-protected actions" do
      allow(controller).to receive(:action_name).and_return("free_action")
      expect(controller.send(:x402_protected_action?)).to be false
    end
  end

  describe "#x402_payment_required_json" do
    it "generates x402-compliant JSON with controller-specific pricing" do
      allow(controller).to receive(:action_name).and_return("premium_action")

      json = controller.send(:x402_payment_required_json)

      expect(json[:x402Version]).to eq(1)
      expect(json[:accepts]).to be_an(Array)

      accept = json[:accepts][0]
      # 50 cents with USDC (6 decimals) = 500,000 atomic units
      expect(accept[:maxAmountRequired]).to eq("500000")
    end

    it "uses global config when no controller-specific pricing" do
      # Create a controller without custom pricing
      class SimpleController < ActionController::Base
        include RailsX402::ControllerConcern

        requires_x402_payment_for :show
      end

      simple = SimpleController.new
      allow(simple).to receive_messages(request: request, action_name: "show")

      json = simple.send(:x402_payment_required_json)

      accept = json[:accepts][0]
      # 100 cents (global config) with USDC = 1,000,000 atomic units
      expect(accept[:maxAmountRequired]).to eq("1000000")
    end
  end
end
