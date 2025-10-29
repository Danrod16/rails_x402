# x402 Payment Facilitator Example

This is a simple mock payment facilitator service for testing the `rails_x402` gem. In production, you would replace this with a real payment gateway integration (e.g., Coinbase Commerce, Circle, etc.).

## What is a Facilitator?

A facilitator is a service that:
1. Receives payment verification requests
2. Validates cryptographic signatures or payment proofs
3. Confirms payments on-chain or through payment gateways
4. Returns verification status

## Running the Facilitator

```bash
# Install dependencies
bundle install

# Start the server (default port: 9393)
bundle exec rackup -p 9393

# Or with Puma for better performance
bundle exec puma config.ru -p 9393
```

## API Endpoints

### POST /verify

Verify a payment header.

**Request:**
```json
{
  "payment_header": "SIG_abc123",
  "resource": "/premium/content",
  "amount_atomic": "5000000",
  "asset": "USDC",
  "network": "base-mainnet",
  "nonce": "random_nonce",
  "expires_at": "2025-01-01T00:00:00Z"
}
```

**Response (Success):**
```json
{
  "verified": true,
  "tx": "0x...",
  "timestamp": 1234567890,
  "verifier": "x402-facilitator-example"
}
```

**Response (Failure):**
```json
{
  "verified": false,
  "error": "Invalid payment signature",
  "timestamp": 1234567890
}
```

### GET /methods

List accepted payment methods.

**Response:**
```json
{
  "accepts": [
    { "asset": "USDC", "network": "base-mainnet", "min_amount": "10000" },
    { "asset": "USDT", "network": "base-mainnet", "min_amount": "10000" },
    { "asset": "DAI", "network": "ethereum-mainnet", "min_amount": "1000000000000000" }
  ]
}
```

### GET /health

Health check endpoint.

**Response:**
```json
{
  "status": "ok",
  "service": "x402-facilitator"
}
```

## Testing with curl

```bash
# Health check
curl http://localhost:9393/health

# Verify TEST_OK payment (always passes)
curl -X POST http://localhost:9393/verify \
  -H "Content-Type: application/json" \
  -d '{
    "payment_header": "TEST_OK",
    "resource": "/premium",
    "amount_atomic": "5000000",
    "asset": "USDC",
    "network": "base-mainnet"
  }'

# Verify signed payment (passes if starts with SIG_)
curl -X POST http://localhost:9393/verify \
  -H "Content-Type: application/json" \
  -d '{
    "payment_header": "SIG_abc123def456",
    "resource": "/premium",
    "amount_atomic": "5000000",
    "asset": "USDC",
    "network": "base-mainnet"
  }'

# Verify invalid payment (fails)
curl -X POST http://localhost:9393/verify \
  -H "Content-Type: application/json" \
  -d '{
    "payment_header": "INVALID",
    "resource": "/premium",
    "amount_atomic": "5000000",
    "asset": "USDC",
    "network": "base-mainnet"
  }'

# List accepted methods
curl http://localhost:9393/methods
```

## Integration with rails_x402

To use this facilitator with your Rails app:

```ruby
# config/initializers/rails_x402.rb
RailsX402.configure do |config|
  config.facilitator_url = "http://localhost:9393"
  # ... other config
end
```

Or via environment variable:

```bash
export X402_FACILITATOR_URL="http://localhost:9393"
```

## Production Considerations

This is a **test facilitator** only. For production:

1. **Real cryptographic verification**: Validate ECDSA/EdDSA signatures
2. **On-chain verification**: Check blockchain transactions
3. **Database storage**: Store payment records and prevent replay attacks
4. **Rate limiting**: Protect against DoS
5. **Authentication**: Secure the facilitator API
6. **Monitoring**: Log all verification attempts
7. **Nonce validation**: Track and expire nonces
8. **Time validation**: Check expiresAt timestamps

## Example Production Integrations

- **Coinbase Commerce**: Use their API to verify payments
- **Circle**: Integrate with Circle's USDC infrastructure
- **Lightning Network**: Verify Lightning invoices
- **Custom blockchain**: Build your own verification logic

## License

MIT License - Same as rails_x402 gem

