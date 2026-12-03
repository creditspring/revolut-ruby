# frozen_string_literal: true

require 'revolut/connection'
require 'revolut/configuration'

require 'revolut/clients/accounts'
require 'revolut/clients/counterparties'
require 'revolut/clients/exchanges'
require 'revolut/clients/payment_drafts'
require 'revolut/clients/payments'
require 'revolut/clients/webhooks'

module Revolut
  # Wrapper class for all actions.
  class Client
    include Revolut::Clients::Accounts
    include Revolut::Clients::Counterparties
    include Revolut::Clients::Exchanges
    include Revolut::Clients::PaymentDrafts
    include Revolut::Clients::Payments
    include Revolut::Clients::Webhooks

    # Initialize client.
    #
    # @param options [Hash] A customizable set of options.
    # @option options [String] :api_key API Key provider from Revlut.
    # @option options [String] :environment Environment (Production/Sanbox).
    # @option options [Integer] :timeout Open/read timeout in seconds (default: Net::HTTP 60s).
    # @option options [String] :signing_key Ed25519 private key (PEM) of an API Console key.
    #   When set, each request is signed.
    def initialize(options = {})
      config.api_key = options[:api_key] if options[:api_key]
      config.signing_key = options[:signing_key] if options[:signing_key]
      config.environment = options[:environment] if options[:environment]
      config.timeout = options[:timeout]
    end

    # @return [Configuration]
    def config
      @config ||= Configuration.new
    end
    alias configuration config

    # Configure client with a block of settings.
    def configure
      yield(config) if block_given?
      true
    end

    # @return [Connection]
    def connection
      @connection ||= Connection.new(self)
    end
  end
end
