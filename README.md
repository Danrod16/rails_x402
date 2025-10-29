# RailsX402

A Ruby gem implementing the x402 protocol for HTTP 402 Payment Required responses in Rails 7+ and 8+ applications. Enable micropayments and pay-per-use APIs with cryptocurrency payments using USDC, DAI, or other digital assets.

[![Ruby](https://github.com/Danrod16/rails_x402/workflows/Ruby/badge.svg)](https://github.com/Danrod16/rails_x402/actions)
[![Gem Version](https://badge.fury.io/rb/rails_x402.svg)](https://badge.fury.io/rb/rails_x402)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## What is x402?

The x402 protocol uses HTTP 402 (Payment Required) to implement micropayments for web APIs. When a client requests a paid resource without valid payment:

1. Server returns **402 Payment Required** with payment details (wallet address, amount, asset)
2. Client makes payment and includes proof in `X-PAYMENT` header
3. Server verifies payment and grants access

**Perfect for:**
- Pay-per-use APIs
- Premium content endpoints
- Micropayment services ($0.01 - $10.00)
- AI API monetization
- Data marketplace APIs

## Features

- 🔒 **x402 Protocol Compliant** - Standard JSON response format
- 💰 **Multi-Asset Support** - USDC, USDT, DAI, Bitcoin, Ethereum
- 🎯 **Per-Action Pricing** - Different prices for different endpoints
- ⚡ **Low Fees** - Optimized for Base network (~$0.01 transaction fees)
- 🔌 **Pluggable Verifiers** - Test, Facilitator, or custom verification
- 📊 **Atomic Units** - Automatic conversion to blockchain precision
- 🛡️ **Replay Protection** - Nonce and expiry timestamps
- 🚀 **Rails Integration** - Middleware + Controller concern

## Requirements

- Ruby >= 3.1.0
- Rails >= 7.0

## Installation

Add to your Gemfile:

```ruby
gem "rails_x402"
```

Install:

```bash
bundle install
```

## Quick Start

### 1. Configure the Gem

Create `config/initializers/rails_x402.rb`:

```ruby
RailsX402.configure do |config|
  config.network = "base-mainnet"     # Blockchain network
  config.asset = "USDC"               # Payment asset
  config.wallet_address = ENV["X402_WALLET"]
  config.price_cents = 5              # Default: $0.05
  config.price_currency = "USD"
  config.facilitator_url = ENV["X402_FACILITATOR_URL"]  # Optional
end
```

### 2. Protect Controller Actions

```ruby
class PremiumController < ApplicationController
  include RailsX402::ControllerConcern

  # Require payment for specific actions
  requires_x402_payment_for :show, price_cents: 50, currency: "USD"

  def show
    render json: { secret: "🎉 Premium content!" }
  end
end
```

### 3. Test It

```bash
# Without payment → 402
curl http://localhost:3000/premium

# With payment → 200
curl -H "X-PAYMENT: TEST_OK" http://localhost:3000/premium
```

## Configuration Options

| Option | Type | Description | Default | Env Var |
|--------|------|-------------|---------|---------|
| `network` | String | Blockchain network | `"base-mainnet"` | - |
| `asset` | String | Cryptocurrency asset | `"USDC"` | - |
| `wallet_address` | String | Your wallet address | `nil` | `X402_WALLET` |
| `price_cents` | Integer | Default price in cents | `5` | - |
| `price_currency` | String | Fiat currency | `"USD"` | - |
| `facilitator_url` | String | Payment verifier URL | `nil` | `X402_FACILITATOR_URL` |
| `signing_public_key` | String | Public key for verification | `nil` | `X402_SIGNING_PUBLIC_KEY` |

### Supported Assets

| Asset | Network | Decimals | $1.00 = Atomic Units |
|-------|---------|----------|----------------------|
| USDC | base-mainnet | 6 | 1,000,000 |
| USDT | base-mainnet | 6 | 1,000,000 |
| DAI | ethereum-mainnet | 18 | 1,000,000,000,000,000,000 |
| bitcoin | bitcoin-mainnet | 8 | 100,000,000 |
| ethereum | ethereum-mainnet | 18 | 1,000,000,000,000,000,000 |

## Usage

### Middleware (Automatic)

The middleware is automatically inserted into Rails and intercepts all requests. If no valid payment is found, it returns 402.

### Controller Concern (Granular Control)

Protect specific actions with custom pricing:

```ruby
class ApiController < ApplicationController
  include RailsX402::ControllerConcern

  # Protect multiple actions
  requires_x402_payment_for :expensive, :premium, price_cents: 500  # $5.00
  requires_x402_payment_for :basic, price_cents: 10                 # $0.10

  def expensive
    render json: { data: "Expensive API call" }
  end

  def premium
    render json: { data: "Premium data" }
  end

  def basic
    render json: { data: "Basic data" }
  end

  # This action is free
  def free
    render json: { data: "Free data" }
  end
end
```

### Manual Rack Integration

For non-Rails Rack apps:

```ruby
require "rails_x402"

RailsX402.configure do |config|
  config.wallet_address = "0xYourWallet"
  config.price_cents = 100
end

use RailsX402::Middleware

run YourApp
```

## x402 Protocol Response

When payment is required, the server returns:

**Status:** `402 Payment Required`

**Headers:**
```
Content-Type: application/json
X-Payment-Network: base-mainnet
X-Payment-Asset: USDC
```

**Body:**
```json
{
  "x402Version": 1,
  "accepts": [{
    "scheme": "exact",
    "network": "base-mainnet",
    "resource": "/premium",
    "description": "Access requires payment",
    "payTo": "0x1234567890abcdef1234567890abcdef12345678",
    "asset": "USDC",
    "maxAmountRequired": "500000",
    "nonce": "a1b2c3d4e5f6789...",
    "expiresAt": "2025-10-30T10:45:00Z"
  }]
}
```

## Payment Verification

### Test Verifier (Development)

For development/testing, use the built-in Test verifier:

```ruby
# No facilitator_url set → uses Test verifier
# X-PAYMENT: TEST_OK → Always grants access
# X-PAYMENT: <other> → Always denies
```

### Facilitator Verifier (Production)

Use an external payment facilitator:

```ruby
RailsX402.configure do |config|
  config.facilitator_url = "https://facilitator.example.com"
end
```

The facilitator receives:
```json
{
  "payment_header": "SIG_abc123...",
  "resource": "/premium",
  "amount_atomic": "5000000",
  "asset": "USDC",
  "network": "base-mainnet",
  "nonce": "...",
  "expires_at": "..."
}
```

Returns:
```json
{
  "verified": true,
  "tx": "0x..."
}
```

### Custom Verifier

Implement your own verifier:

```ruby
class MyVerifier < RailsX402::Verifier::Base
  def verify(payment_header:, **args)
    # Your verification logic
    # Return true if valid, false otherwise
  end
end

# In initializer:
RailsX402.configuration.verifier = MyVerifier.new
```

## Example Applications

The gem includes complete examples in the `examples/` directory:

### 1. Example Facilitator

A mock payment facilitator service using Sinatra:

```bash
cd examples/facilitator
bundle install
bundle exec rackup -p 9393
```

[Full facilitator documentation →](examples/facilitator/README.md)

### 2. Demo Rails App

A Rails API app demonstrating x402 integration:

```bash
cd ../x402_demo
bundle install
bin/rails server
```

[Full demo documentation →](examples/README.md)

## How It Works

```
┌─────────────┐
│   Client    │
└──────┬──────┘
       │ GET /premium (no X-PAYMENT)
       ▼
┌─────────────────────┐
│  rails_x402         │
│  Middleware/Concern │
│  ┌───────────────┐  │
│  │ Check header  │  │
│  └───────┬───────┘  │
│          │ None     │
│  ┌───────▼───────┐  │
│  │ Generate 402  │  │
│  │ with payment  │  │
│  │ details       │  │
│  └───────────────┘  │
└──────┬──────────────┘
       │ 402 Payment Required
       ▼
┌─────────────────┐
│ Client receives │
│ payment details │
└────────┬────────┘
         │ User makes payment
         ▼
┌─────────────┐
│   Client    │
└──────┬──────┘
       │ GET /premium
       │ X-PAYMENT: <proof>
       ▼
┌─────────────────────┐        ┌────────────────┐
│  rails_x402         │        │  Facilitator   │
│  ┌───────────────┐  │        │  (optional)    │
│  │ Check header  │  │        │                │
│  └───────┬───────┘  │        │  ┌──────────┐  │
│          │ Present  │        │  │ Verify   │  │
│  ┌───────▼───────┐  │◄───────┤  │ signature│  │
│  │ Verify via    │  │ POST   │  │ or tx    │  │
│  │ facilitator   │  ├───────►│  └──────────┘  │
│  └───────┬───────┘  │        └────────────────┘
│          │ Valid    │
│  ┌───────▼───────┐  │
│  │ Pass through  │  │
│  └───────────────┘  │
└──────┬──────────────┘
       │ 200 OK
       ▼
┌─────────────┐
│   Client    │
│ Gets content│
└─────────────┘
```

## Security & Best Practices

### Development
- Use `TEST_OK` payment header for testing
- No facilitator needed
- Configure via environment variables

### Production
1. **Wallet Security**
   - Use hardware wallet or secure key management
   - Set `X402_WALLET` via environment variable
   - Never commit wallet addresses to git

2. **Facilitator**
   - Use HTTPS only
   - Implement signature verification (ECDSA/EdDSA)
   - Validate on-chain transactions
   - Rate limit verification requests

3. **Replay Protection**
   - Store nonces in Redis/database
   - Check nonce uniqueness before verification
   - Validate `expiresAt` timestamps
   - Handle clock skew (±30 seconds)

4. **Monitoring**
   - Log all 402 responses
   - Track verification success/failure rates
   - Monitor payment amounts and assets
   - Alert on suspicious patterns

5. **Error Handling**
   - Graceful degradation if facilitator is down
   - Clear error messages in 402 responses
   - Timeout verification requests (5 seconds)

## Testing

### Run Tests

```bash
bundle exec rspec
```

### Run Linter

```bash
bundle exec rubocop
```

### Example RSpec Test

```ruby
RSpec.describe Api::PremiumController, type: :request do
  describe "GET /premium" do
    context "without payment" do
      it "returns 402 Payment Required" do
        get "/premium"
        
        expect(response).to have_http_status(:payment_required)
        json = JSON.parse(response.body)
        expect(json["x402Version"]).to eq(1)
      end
    end

    context "with valid payment" do
      it "returns premium content" do
        get "/premium", headers: { "X-PAYMENT" => "TEST_OK" }
        
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
```

## Atomic Units Conversion

The gem automatically converts cents to atomic units:

```ruby
# $5.00 with USDC (6 decimals)
RailsX402::Money.atomic_units_for(
  asset: "USDC",
  price_cents: 500,
  price_currency: "USD"
)
# => 5000000 (5.00 * 10^6)

# $5.00 with DAI (18 decimals)
RailsX402::Money.atomic_units_for(
  asset: "DAI",
  price_cents: 500,
  price_currency: "USD"
)
# => 5000000000000000000 (5.00 * 10^18)
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/Danrod16/rails_x402.

1. Fork it
2. Create your feature branch (`git checkout -b my-feature`)
3. Commit your changes (`git commit -am 'Add feature'`)
4. Push to the branch (`git push origin my-feature`)
5. Create a Pull Request

## Roadmap

- [ ] Additional verifier adapters (Coinbase Commerce, Circle)
- [ ] Lightning Network support
- [ ] Payment analytics dashboard
- [ ] Rails generators for configuration
- [ ] Route-based payment requirements
- [ ] Subscription/recurring payment support
- [ ] Multi-signature wallet support
- [ ] Payment batching
- [ ] WebSocket payment notifications

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Credits

Created and maintained by [Daniel Rodriguez Romero](https://github.com/Danrod16).

Special thanks to the x402 protocol community and all contributors.

## Support

- **GitHub Issues**: [https://github.com/Danrod16/rails_x402/issues](https://github.com/Danrod16/rails_x402/issues)
- **Documentation**: [https://github.com/Danrod16/rails_x402/wiki](https://github.com/Danrod16/rails_x402/wiki)
- **Examples**: [examples/](examples/)

---

Made with ❤️ for the Rails and crypto communities
