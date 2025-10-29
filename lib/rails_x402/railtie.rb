# frozen_string_literal: true

require "rails/railtie"

module RailsX402
  class Railtie < Rails::Railtie
    initializer "rails_x402.configure_middleware" do |app|
      # Auto-load the middleware into the Rails application stack
      # Insert before ActionDispatch::ShowExceptions to catch payment requirements early
      app.middleware.insert_before ActionDispatch::ShowExceptions, RailsX402::Middleware
    end

    config.before_configuration do
      # Allow configuration to be set before the application initializes
      RailsX402.configure do |config|
        # Default configuration will be used unless overridden
      end
    end
  end
end
