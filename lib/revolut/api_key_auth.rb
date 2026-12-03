# frozen_string_literal: true

require 'faraday'

module Revolut
  # Faraday middleware that signs requests made with a Revolut API Console key.
  # Signature: Base64(Ed25519(timestamp + METHOD + path + query + body)).
  # @see https://developer.revolut.com/docs/guides/api-console/make-a-request#signature-generation
  class ApiKeyAuth < Faraday::Middleware
    TIMESTAMP_HEADER = 'Revolut-Api-Timestamp'
    SIGNATURE_HEADER = 'Revolut-Api-Signature'

    # @param signing_key [OpenSSL::PKey::PKey] Ed25519 private key.
    def initialize(app, signing_key:)
      super(app)
      @signing_key = signing_key
    end

    # Runs last in the request stack, so env holds the final encoded URL and body.
    def on_request(env)
      timestamp = Process.clock_gettime(Process::CLOCK_REALTIME, :millisecond).to_s
      message = "#{timestamp}#{env.method.to_s.upcase}#{env.url.path}#{env.url.query}#{env.body}"

      env.request_headers[TIMESTAMP_HEADER] = timestamp
      # pack('m0') is strict Base64 without the base64 gem (not a default gem since Ruby 3.4).
      env.request_headers[SIGNATURE_HEADER] = [@signing_key.sign(nil, message)].pack('m0')
    end
  end
end
