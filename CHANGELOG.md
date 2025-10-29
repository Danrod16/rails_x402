# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2025-10-29

### Added

#### Core x402 Protocol Implementation
- Full x402 protocol v1 compliance with standardized JSON response format
- Rack middleware that intercepts requests and returns 402 Payment Required
- Automatic Rails integration via Railtie
- Configuration system supporting base-mainnet, USDC, and multiple assets
- Environment variable support (X402_WALLET, X402_FACILITATOR_URL, X402_SIGNING_PUBLIC_KEY)

#### Payment Verification
- Pluggable verifier system with three built-in verifiers:
  - **Test Verifier**: Accepts "TEST_OK" for development/testing
  - **Facilitator Verifier**: HTTP POST to external verification service
  - **Null Verifier**: Always denies (for testing 402 responses)
- Automatic verifier selection based on configuration
- Timeout and error handling for facilitator requests

#### Atomic Units & Money Handling
- Automatic conversion from cents to blockchain atomic units
- Support for multiple assets with different decimal places:
  - USDC (6 decimals)
  - USDT (6 decimals)
  - DAI (18 decimals)
  - Bitcoin (8 decimals)
  - Ethereum (18 decimals)
- Validation and error handling for price calculations

#### Rails Controller Integration
- Controller concern for granular per-action payment requirements
- Method: `requires_x402_payment_for :action, price_cents: X, currency: "USD"`
- Override default pricing per controller/action
- Automatic 402 response rendering with x402-compliant JSON

#### Security Features
- Nonce generation for replay protection (32-character hex)
- Expiry timestamps (ISO8601 format, default +10 minutes)
- Request path validation in payment responses
- Secure header checking (X-PAYMENT)

#### Example Applications
- **Facilitator Example**: Complete Sinatra-based payment facilitator
  - POST /verify endpoint for payment verification
  - GET /methods for supported payment methods
  - GET /health for health checks
  - Simulates signature verification (SIG_ prefix)
- **Rails Demo App**: Full Rails 8 API application
  - Premium controller with protected endpoints
  - Configuration examples
  - curl test examples
  - Complete documentation

#### Documentation
- Comprehensive README with:
  - Quick start guide
  - Configuration reference
  - Usage examples
  - Security best practices
  - Testing guide
  - Architecture diagrams
- Examples README with:
  - Multiple testing scenarios
  - Atomic units conversion tables
  - Facilitator integration guide
  - Troubleshooting section
- Facilitator README with API documentation
- Demo app README with curl examples

#### Testing & Quality
- 65+ RSpec examples with 100% pass rate
- Full test coverage for:
  - Configuration and validation
  - Middleware x402 protocol compliance
  - Atomic units calculations
  - Response generation
  - Verifier system (Test, Facilitator, Null)
  - Controller concern integration
- WebMock integration for HTTP testing
- RuboCop configuration targeting Ruby 3.2
- GitHub Actions CI pipeline running tests and linting
- RBS type signatures for type checking

#### Dependencies
- rack >= 2.0
- railties >= 7.0
- activesupport >= 7.0
- actionpack >= 7.0 (for controller concern)

### Changed
- Updated default configuration to use base-mainnet and USDC (from bitcoin/mainnet)
- Changed default price from 100 cents to 5 cents ($0.05 for micropayments)
- Middleware now uses Response module for JSON generation
- Configuration reads from environment variables by default

### Technical Details
- x402 protocol version: 1
- JSON response includes: x402Version, accepts array with scheme, network, resource, payTo, asset, maxAmountRequired, nonce, expiresAt
- Headers: Content-Type: application/json, X-Payment-Network, X-Payment-Asset
- Payment header: X-PAYMENT (not X-Payment-Token)
- Facilitator POST /verify with JSON payload
- Ruby version: >= 3.1.0
- Rails version: >= 7.0

[Unreleased]: https://github.com/Danrod16/rails_x402/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/Danrod16/rails_x402/releases/tag/v0.1.0

