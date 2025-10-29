# RailsX402

A Rack middleware gem for handling HTTP 402 Payment Required responses in Rails 7+ and 8+ applications. Seamlessly integrate payment gateways, cryptocurrency wallets, and flexible pricing options into your Rails application.

[![Ruby](https://github.com/Danrod16/rails_x402/workflows/Ruby/badge.svg)](https://github.com/Danrod16/rails_x402/actions)
[![Gem Version](https://badge.fury.io/rb/rails_x402.svg)](https://badge.fury.io/rb/rails_x402)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Features

- 🔒 HTTP 402 Payment Required middleware for Rails applications
- 💰 Configurable payment options (cryptocurrency wallets, pricing, networks)
- 🚀 Auto-loads into Rails middleware stack
- ⚡ Compatible with Rails 7.0, 7.1, and 8.0
- 🎯 Supports Ruby 3.1, 3.2, and 3.3
- 🧪 Fully tested with RSpec
- 📝 Type signatures with RBS

## Requirements

- Ruby >= 3.1.0
- Rails >= 7.0

## Installation

Add this line to your application's Gemfile:

```ruby
gem "rails_x402"
```

And then execute:

```bash
bundle install
```

Or install it yourself as:

```bash
gem install rails_x402
```

## Quick Start

### Basic Configuration

Create an initializer at `config/initializers/rails_x402.rb`:

```ruby
# config/initializers/rails_x402.rb
RailsX402.configure do |config|
  config.network = "mainnet"
  config.asset = "bitcoin"
  config.wallet_address = "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh"
  config.price_cents = 500 # $5.00 USD
  config.price_currency = "USD"
  config.facilitator_url = "https://payment.example.com/pay"
  config.signing_public_key = "your_public_key_here" # optional
end
```

### Configuration Options

| Option | Type | Description | Default |
|--------|------|-------------|---------|
| `network` | String | Payment network (mainnet, testnet, etc.) | `"mainnet"` |
| `asset` | String | Cryptocurrency asset (bitcoin, ethereum, etc.) | `"bitcoin"` |
| `wallet_address` | String | Your wallet address for receiving payments | `nil` (required) |
| `price_cents` | Integer | Price in cents | `100` |
| `price_currency` | String | Currency code (USD, EUR, etc.) | `"USD"` |
| `facilitator_url` | String | URL to payment facilitator/gateway | `nil` (optional) |
| `signing_public_key` | String | Public key for payment verification | `nil` (optional) |

### Minimal Example

The middleware automatically intercepts requests without valid payment tokens and returns a 402 response:

```ruby
# The middleware is automatically loaded in Rails applications
# When a request comes in without a valid X-Payment-Token header:

# Request:
GET /api/premium-content HTTP/1.1

# Response:
HTTP/1.1 402 Payment Required
Content-Type: application/json
X-Payment-Network: mainnet
X-Payment-Asset: bitcoin

{
  "error": "Payment Required",
  "message": "This resource requires payment to access",
  "payment_details": {
    "network": "mainnet",
    "asset": "bitcoin",
    "wallet_address": "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh",
    "price": {
      "amount": 500,
      "currency": "USD"
    },
    "facilitator_url": "https://payment.example.com/pay"
  }
}
```

## Usage in Rails

### Automatic Integration

RailsX402 automatically integrates with Rails applications through a Railtie. The middleware is inserted before `ActionDispatch::ShowExceptions` in the middleware stack.

### Manual Rack Integration

For non-Rails Rack applications:

```ruby
require "rails_x402"

RailsX402.configure do |config|
  config.wallet_address = "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh"
  config.price_cents = 250
end

use RailsX402::Middleware

run YourApp
```

### Payment Verification

The middleware checks for the `X-Payment-Token` header. You can extend the middleware to implement your own payment verification logic:

```ruby
# lib/custom_payment_middleware.rb
class CustomPaymentMiddleware < RailsX402::Middleware
  private

  def payment_required?(request)
    # Custom logic to verify payment
    # Return false if payment is valid, true if payment is required
    payment_token = request.env["HTTP_X_PAYMENT_TOKEN"]
    
    return true if payment_token.nil?
    
    # Verify token with your payment service
    !PaymentService.verify_token(payment_token)
  end
end
```

Then use your custom middleware:

```ruby
# config/application.rb
config.middleware.insert_before ActionDispatch::ShowExceptions, CustomPaymentMiddleware
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`.

### Running Tests

```bash
bundle exec rspec
```

### Running Linter

```bash
bundle exec rubocop
```

### Running All Checks

```bash
bundle exec rake
```

## Testing Your Integration

Here's an example RSpec test for a Rails controller using RailsX402:

```ruby
RSpec.describe Api::PremiumController, type: :request do
  describe "GET /api/premium-content" do
    context "without payment token" do
      it "returns 402 Payment Required" do
        get "/api/premium-content"
        
        expect(response).to have_http_status(:payment_required)
        json = JSON.parse(response.body)
        expect(json["error"]).to eq("Payment Required")
      end
    end

    context "with valid payment token" do
      it "returns premium content" do
        get "/api/premium-content", headers: { "X-Payment-Token" => "valid_token" }
        
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
```

## Configuration Validation

You can validate your configuration:

```ruby
begin
  RailsX402.configuration.validate!
  puts "Configuration is valid!"
rescue RailsX402::ConfigurationError => e
  puts "Configuration error: #{e.message}"
end
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/Danrod16/rails_x402. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/Danrod16/rails_x402/blob/main/CODE_OF_CONDUCT.md).

1. Fork it
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create a new Pull Request

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the RailsX402 project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/Danrod16/rails_x402/blob/main/CODE_OF_CONDUCT.md).

## Credits

Created and maintained by [Daniel Rodriguez](https://github.com/Danrod16).

## Roadmap

- [ ] Add support for multiple payment methods
- [ ] Implement payment token generation utilities
- [ ] Add webhook support for payment confirmation
- [ ] Create Rails generators for configuration files
- [ ] Add support for conditional payment requirements (e.g., based on routes, user roles)
- [ ] Integration with popular payment gateways (Stripe, PayPal, etc.)
- [ ] Lightning Network support
- [ ] Payment analytics and reporting

## Support

For questions or issues, please:
- Open an issue on [GitHub](https://github.com/Danrod16/rails_x402/issues)
- Check the [documentation](https://github.com/Danrod16/rails_x402/wiki)

---

Made with ❤️ for the Rails community

