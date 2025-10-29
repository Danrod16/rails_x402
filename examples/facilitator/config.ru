# frozen_string_literal: true

require "sinatra"
require "json"

# Simple x402 Payment Facilitator
# This is a mock facilitator for testing purposes
class X402Facilitator < Sinatra::Base
  set :show_exceptions, false

  before do
    content_type :json
  end

  # Health check endpoint
  get "/health" do
    { status: "ok", service: "x402-facilitator" }.to_json
  end

  # Verify payment endpoint
  # Accepts: payment_header, resource, amount_atomic, asset, network
  # Returns: { verified: true/false, tx: "..." }
  post "/verify" do
    request.body.rewind
    payload = JSON.parse(request.body.read)

    payment_header = payload["payment_header"]
    resource = payload["resource"]
    amount_atomic = payload["amount_atomic"]
    asset = payload["asset"]
    network = payload["network"]

    puts "[Facilitator] Verification request:"
    puts "  Payment Header: #{payment_header}"
    puts "  Resource: #{resource}"
    puts "  Amount: #{amount_atomic} #{asset}"
    puts "  Network: #{network}"

    # Simple verification logic:
    # - TEST_OK always passes
    # - Headers starting with SIG_ pass (simulating signed payments)
    # - Everything else fails
    verified = case payment_header
               when "TEST_OK"
                 true
               when /^SIG_/
                 true
               else
                 false
               end

    if verified
      {
        verified: true,
        tx: "0x#{SecureRandom.hex(32)}",
        timestamp: Time.now.to_i,
        verifier: "x402-facilitator-example"
      }.to_json
    else
      {
        verified: false,
        error: "Invalid payment signature",
        timestamp: Time.now.to_i
      }.to_json
    end
  end

  # List accepted payment methods
  get "/methods" do
    {
      accepts: [
        { asset: "USDC", network: "base-mainnet", min_amount: "10000" },
        { asset: "USDT", network: "base-mainnet", min_amount: "10000" },
        { asset: "DAI", network: "ethereum-mainnet", min_amount: "1000000000000000" }
      ]
    }.to_json
  end

  # Catch-all 404
  not_found do
    { error: "Not Found", path: request.path }.to_json
  end

  # Error handler
  error do
    { error: "Internal Server Error", message: env["sinatra.error"].message }.to_json
  end
end

run X402Facilitator
