#!/usr/bin/env ruby
# frozen_string_literal: true

#
# DigiCert Global Root G2 Compatibility Checker
#
# Verifies if the runtime environment's trust store contains DigiCert Global Root G2
# in preparation for Salesforce's certificate migration starting February 5, 2026.
#

require 'net/http'
require 'openssl'
require 'json'
require 'time'

G2_CERT_URL = 'https://cacerts.digicert.com/DigiCertGlobalRootG2.crt'

# Calculates SHA256 fingerprint (colon-separated uppercase format)
def fingerprint256(cert)
  digest = OpenSSL::Digest::SHA256.digest(cert.to_der)
  digest.unpack1('H*').upcase.scan(/../).join(':')
end

# Fetches the SHA256 fingerprint of DigiCert Global Root G2
def fetch_g2_fingerprint
  uri = URI(G2_CERT_URL)
  response = Net::HTTP.get_response(uri)
  der = response.body
  cert = OpenSSL::X509::Certificate.new(der)
  fingerprint256(cert)
end

# Loads root certificates from the system trust store
def load_root_certificates
  certs = []

  # Load from certificate file
  cert_file = ENV['SSL_CERT_FILE'] || OpenSSL::X509::DEFAULT_CERT_FILE
  if File.exist?(cert_file)
    pem_content = File.read(cert_file)
    pem_content.scan(/-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----/m).each do |pem|
      certs << OpenSSL::X509::Certificate.new(pem)
    rescue OpenSSL::X509::CertificateError
      next
    end
  end

  # Load from certificate directory
  cert_dir = ENV['SSL_CERT_DIR'] || OpenSSL::X509::DEFAULT_CERT_DIR
  if Dir.exist?(cert_dir)
    Dir.glob(File.join(cert_dir, '*')).each do |file|
      next unless File.file?(file)

      content = File.read(file)
      if content.include?('-----BEGIN CERTIFICATE-----')
        content.scan(/-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----/m).each do |pem|
          certs << OpenSSL::X509::Certificate.new(pem)
        rescue OpenSSL::X509::CertificateError
          next
        end
      else
        certs << OpenSSL::X509::Certificate.new(content)
      end
    rescue OpenSSL::X509::CertificateError
      next
    end
  end

  certs
end

# Main handler (AWS Lambda compatible)
def handler(event: nil, context: nil)
  g2_fingerprint = fetch_g2_fingerprint
  root_certs = load_root_certificates

  has_g2_root = root_certs.any? do |cert|
    fingerprint256(cert) == g2_fingerprint
  end

  message = if has_g2_root
              'Supported: DigiCert Global Root G2 is present in the trust store'
            else
              'Not supported: DigiCert Global Root G2 is not in the trust store. This may affect Salesforce connectivity.'
            end

  {
    statusCode: 200,
    body: {
      supported: has_g2_root,
      message: message,
      checkedAt: Time.now.utc.iso8601,
      runtime: "Ruby #{RUBY_VERSION}"
    }.to_json
  }
end

# CLI execution
if __FILE__ == $PROGRAM_NAME
  result = handler
  puts JSON.pretty_generate(JSON.parse(result[:body]))
end
