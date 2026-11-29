# frozen_string_literal: true

Rswag::Api.configure do |c|
  # Specify a root folder where Swagger JSON files are located
  # This is used by the Swagger middleware to serve requests for API descriptions
  # NOTE: If you're using rswag-specs to generate Swagger, you'll need to ensure
  # that it's configured to generate files in the same folder
  c.openapi_root = Rails.root.to_s + "/swagger"

  # API doc "Try it out" must target the server the doc is served from:
  # without CORS, requests to any other host are blocked by the browser.
  # A relative URL is resolved by swagger-ui against the page origin.
  c.swagger_filter = lambda do |swagger, _env|
    swagger["servers"] = [{ "url" => Rails.application.config.relative_url_root.presence || "/",
                            "description" => "This server" }]
  end
end
