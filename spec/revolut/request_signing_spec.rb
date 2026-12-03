# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Revolut::Client, 'request signing' do
  # Demo key, timestamp and expected signatures from
  # https://developer.revolut.com/docs/guides/api-console/make-a-request#verify-your-signature
  let(:demo_private_key) do
    <<~PEM
      -----BEGIN PRIVATE KEY-----
      MC4CAQAwBQYDK2VwBCIEIJlVQCVDhqI3k4Z4DXDydAu7Mtzgu+EWRClctYhXn/MK
      -----END PRIVATE KEY-----
    PEM
  end
  let(:demo_timestamp) { 1_783_616_701_644 }
  let(:client) { described_class.new(api_key: 'test_key', signing_key: demo_private_key) }

  def freeze_clock_at(milliseconds)
    allow(Process).to receive(:clock_gettime).and_call_original
    allow(Process).to receive(:clock_gettime).with(Process::CLOCK_REALTIME, :millisecond).and_return(milliseconds)
  end

  def signed_headers(signature)
    {
      'Authorization' => 'Bearer test_key',
      'Revolut-Api-Timestamp' => demo_timestamp.to_s,
      'Revolut-Api-Signature' => signature
    }
  end

  context 'with the clock at the Revolut reference timestamp' do
    before do
      freeze_clock_at(demo_timestamp)
      stub_request(:any, /revolut/).to_return(json_response('accounts/list'))
    end

    it 'signs a GET request with a query like the Revolut reference' do
      client.connection.get('team-members', limit: 10)

      signature = 'kj57qIVzIH12gfaxkxUzFOMbD/KnASmPpRx49AJdUcS+Uhpp9Iowd1fGd3kJ/iFTgADiITLUnZ1udtf7Z0LFAw=='
      expect(a_request(:get, "#{base_url}/team-members?limit=10").with(headers: signed_headers(signature)))
        .to have_been_made
    end

    it 'signs a POST request with its JSON body like the Revolut reference' do
      client.connection.post('accounting-categories', code: '123', name: 'Office supplies')

      signature = 'WVTwvOLip4oPPCPwyzJb/bIxAkTQoIGcPfEyDSiIj4qLYzS30kKC9du6vdV6KemGQJJ/IKFt9c/q1S1stvWvAg=='
      expect(a_request(:post, "#{base_url}/accounting-categories")
        .with(body: '{"code":"123","name":"Office supplies"}', headers: signed_headers(signature)))
        .to have_been_made
    end
  end

  it 'does not sign requests without a signing key' do
    stub_get_command('accounts', 'accounts/list')

    described_class.new(api_key: 'test_key').accounts

    expect(a_request(:get, "#{base_url}/accounts").with do |request|
      !request.headers.key?('Revolut-Api-Signature')
    end).to have_been_made
  end

  it 'rejects a signing key that is not Ed25519' do
    rsa_key = OpenSSL::PKey::RSA.generate(2048).private_to_pem

    expect { described_class.new(api_key: 'test_key', signing_key: rsa_key) }
      .to raise_error(Revolut::Error, /Ed25519/)
  end

  it 'rejects an Ed25519 public key' do
    public_key = OpenSSL::PKey.read(demo_private_key).public_to_pem

    expect { described_class.new(api_key: 'test_key', signing_key: public_key) }
      .to raise_error(Revolut::Error, /Ed25519 private key/)
  end
end
