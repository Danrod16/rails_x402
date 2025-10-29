# rails_x402 Examples

This directory contains example applications and services for testing and demonstrating the `rails_x402` gem.

## Directory Structure

```
examples/
├── facilitator/          # Mock payment facilitator service
│   ├── config.ru        # Sinatra Rack application
│   ├── Gemfile          # Dependencies
│   └── README.md        # Facilitator documentation
```

## Quick Start

### 1. Start the Facilitator (Optional)

The facilitator is a service that verifies payment signatures. It's optional for testing - you can use `X-PAYMENT: TEST_OK` without it.

```bash
cd facilitator
bundle install
bundle exec rackup -p 9393
```

### 2. Start the Demo Rails App

```bash
cd ../../x402_demo
bundle install
bin/rails server -p 3000
```

### 3. Test the Flow

**Without payment (returns 402):**
```bash
curl -i http://localhost:3000/premium
```

**With TEST_OK (succeeds without facilitator):**
```bash
curl -i -H "X-PAYMENT: TEST_OK" http://localhost:3000/premium
```

**With facilitator running:**
```bash
# Set facilitator URL
export X402_FACILITATOR_URL="http://localhost:9393"

# Restart Rails app, then test with signed payment
curl -i -H "X-PAYMENT: SIG_mySignature123" http://localhost:3000/premium
```

## Testing Scenarios

### Scenario 1: Development Mode (No Facilitator)

**Setup:**
- Don't set `X402_FACILITATOR_URL`
- Uses built-in Test verifier

**Behavior:**
- `X-PAYMENT: TEST_OK` → ✅ Access granted
- Any other header → ❌ 402 Payment Required
- No header → ❌ 402 Payment Required

**Example:**
```bash
# Fails - no header
curl http://localhost:3000/premium
# Returns 402

# Succeeds - TEST_OK header
curl -H "X-PAYMENT: TEST_OK" http://localhost:3000/premium
# Returns 200 with content

# Fails - invalid header
curl -H "X-PAYMENT: INVALID" http://localhost:3000/premium
# Returns 402
```

### Scenario 2: With Facilitator

**Setup:**
```bash
# Terminal 1: Start facilitator
cd facilitator
bundle exec rackup -p 9393

# Terminal 2: Configure and start Rails
cd ../x402_demo
export X402_FACILITATOR_URL="http://localhost:9393"
bin/rails server
```

**Behavior:**
- `X-PAYMENT: TEST_OK` → ✅ Always passes (bypass)
- `X-PAYMENT: SIG_*` → ✅ Facilitator verifies (passes if starts with SIG_)
- `X-PAYMENT: <other>` → ❌ Facilitator verification fails
- No header → ❌ 402 Payment Required

**Examples:**
```bash
# Always passes (bypass)
curl -H "X-PAYMENT: TEST_OK" http://localhost:3000/premium

# Passes facilitator (SIG_ prefix)
curl -H "X-PAYMENT: SIG_abc123def456" http://localhost:3000/premium

# Fails facilitator (no SIG_ prefix)
curl -H "X-PAYMENT: random_token" http://localhost:3000/premium

# Fails - no header
curl http://localhost:3000/premium
```

### Scenario 3: Different Assets and Pricing

**Edit `x402_demo/config/initializers/rails_x402.rb`:**
```ruby
RailsX402.configure do |config|
  config.asset = "DAI"          # Change to DAI (18 decimals)
  config.price_cents = 100      # $1.00
  # ...
end
```

**Test:**
```bash
# Restart Rails app
curl http://localhost:3000/premium | jq '.accepts[0]'
```

**Response shows different atomic units:**
```json
{
  "asset": "DAI",
  "maxAmountRequired": "1000000000000000000"  // 1 * 10^18 for $1.00
}
```

### Scenario 4: Per-Action Pricing

**Create a new controller:**
```ruby
class ApiController < ApplicationController
  include RailsX402::ControllerConcern

  # Different prices for different actions
  requires_x402_payment_for :expensive, price_cents: 500    # $5.00
  requires_x402_payment_for :cheap, price_cents: 10         # $0.10

  def expensive
    render json: { data: "Very expensive content" }
  end

  def cheap
    render json: { data: "Cheap content" }
  end

  def free
    render json: { data: "Free content - no payment needed" }
  end
end
```

**Add routes:**
```ruby
get "/api/expensive", to: "api#expensive"
get "/api/cheap", to: "api#cheap"
get "/api/free", to: "api#free"
```

**Test:**
```bash
# Free endpoint - no 402
curl http://localhost:3000/api/free

# Cheap endpoint - requires $0.10
curl http://localhost:3000/api/cheap
# Shows maxAmountRequired: "100000" (100,000 USDC atomic units)

# Expensive endpoint - requires $5.00
curl http://localhost:3000/api/expensive
# Shows maxAmountRequired: "5000000" (5,000,000 USDC atomic units)
```

## Understanding the 402 Response

A typical 402 response looks like:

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
    "nonce": "a1b2c3d4e5f6...",
    "expiresAt": "2025-10-30T10:45:00Z"
  }]
}
```

**Fields:**
- `x402Version`: Protocol version (currently 1)
- `scheme`: Payment scheme ("exact" means exact amount required)
- `network`: Blockchain network (base-mainnet, ethereum-mainnet, etc.)
- `resource`: The path being accessed
- `payTo`: Wallet address to receive payment
- `asset`: Cryptocurrency asset (USDC, DAI, etc.)
- `maxAmountRequired`: Amount in atomic units (for USDC with 6 decimals: 500000 = $0.50)
- `nonce`: Random value for replay protection
- `expiresAt`: ISO8601 timestamp when payment request expires

## Atomic Units Conversion

Different assets have different decimal places:

| Asset | Decimals | $1.00 = Atomic Units |
|-------|----------|----------------------|
| USDC  | 6        | 1,000,000           |
| USDT  | 6        | 1,000,000           |
| DAI   | 18       | 1,000,000,000,000,000,000 |
| bitcoin | 8      | 100,000,000 (satoshis) |
| ethereum | 18    | 1,000,000,000,000,000,000 (wei) |

**Example:**
- Price: $5.00 (500 cents)
- Asset: USDC (6 decimals)
- Calculation: 5.00 * 10^6 = 5,000,000 atomic units

## Customizing the Facilitator

Edit `facilitator/config.ru` to add your own verification logic:

```ruby
post "/verify" do
  request.body.rewind
  payload = JSON.parse(request.body.read)

  # Your custom verification logic here
  # Example: Verify ECDSA signature
  signature_valid = verify_ecdsa_signature(
    payload["payment_header"],
    payload["resource"],
    payload["amount_atomic"]
  )

  if signature_valid
    { verified: true, tx: "0x..." }.to_json
  else
    { verified: false, error: "Invalid signature" }.to_json
  end
end
```

## Production Considerations

These examples are for **testing only**. For production:

1. **Real Payment Gateway**: Integrate with Coinbase Commerce, Circle, or similar
2. **Signature Verification**: Validate cryptographic signatures (ECDSA, EdDSA)
3. **On-Chain Verification**: Check actual blockchain transactions
4. **Nonce Storage**: Store nonces in Redis/database to prevent replay attacks
5. **Expiry Validation**: Check `expiresAt` timestamps
6. **Rate Limiting**: Protect facilitator from DoS
7. **HTTPS Only**: Never use HTTP in production
8. **Monitoring**: Log all verification attempts
9. **Error Handling**: Graceful degradation when facilitator is down

## Troubleshooting

**Problem: 402 responses even with TEST_OK**
- Check that `X-PAYMENT` header is set correctly (not `X-Payment-Token`)
- Verify Rails server picked up configuration changes (restart it)

**Problem: Facilitator not being called**
- Verify `X402_FACILITATOR_URL` environment variable is set
- Check facilitator is running: `curl http://localhost:9393/health`
- Look for error messages in Rails logs

**Problem: Atomic units calculation seems wrong**
- Verify asset configuration matches expected decimals
- Check price_cents is correct (100 cents = $1.00)
- Review Money.atomic_units_for tests

## Further Reading

- [HTTP 402 Payment Required](https://developer.mozilla.org/en-US/docs/Web/HTTP/Status/402)
- [x402 Protocol Specification](https://github.com/x402-protocol/spec) (if available)
- [Base Network Documentation](https://docs.base.org/)
- [USDC Documentation](https://www.circle.com/en/usdc)

## License

MIT License - Same as rails_x402 gem

