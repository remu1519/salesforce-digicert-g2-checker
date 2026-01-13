# salesforce-digicert-g2-checker

A tool to verify if your runtime environment supports DigiCert Global Root G2 for Salesforce's certificate migration.

## Background

Starting February 5, 2026, Salesforce certificates will begin transitioning to certificate chains rooted in DigiCert Global Root G2.

Older runtime environments may not include this root certificate in their trust store, which could cause Salesforce API connections to fail. Use this tool to verify compatibility in advance.

## How It Works

1. Downloads the G2 root certificate from DigiCert
2. Calculates its SHA256 fingerprint
3. Compares against each certificate in the runtime's trust store
4. Determines if G2 is present

This method is more reliable than test site connection checks (avoids false positives from cross-signed certificates).

## Usage

### Node.js

```bash
node src/check.mjs
```

Example output:
```json
{
  "supported": true,
  "message": "Supported: DigiCert Global Root G2 is present in the trust store",
  "checkedAt": "2026-01-13T12:00:00.000Z",
  "runtime": "Node.js v20.10.0"
}
```

### Ruby

```bash
ruby src/check.rb
```

Example output:
```json
{
  "supported": true,
  "message": "Supported: DigiCert Global Root G2 is present in the trust store",
  "checkedAt": "2026-01-13T12:00:00Z",
  "runtime": "Ruby 3.2.0"
}
```

## AWS Lambda Usage

### Node.js

The `handler` function is exported and can be used directly as a Lambda handler.

```javascript
import { handler } from './check.mjs';

// Use as Lambda handler
export { handler };
```

### Ruby

The `handler` method can be specified as the Lambda handler.

```ruby
# lambda_function.rb
require_relative 'check'

def lambda_handler(event:, context:)
  handler(event: event, context: context)
end
```

## Requirements

- Node.js: 16.x or later (`crypto.X509Certificate` required)
- Ruby: 2.7 or later

## Interpreting Results

| supported | Meaning |
|-----------|---------|
| `true` | DigiCert Global Root G2 is in the trust store. Connections will work after Salesforce migration. |
| `false` | DigiCert Global Root G2 is not in the trust store. Runtime update required. |

## If Action Is Required

If you get `supported: false`, consider the following:

1. **Update runtime**: Upgrade Node.js/Ruby to the latest version
2. **For AWS Lambda**: Use a newer runtime version
3. **Manual certificate addition**: Specify a certificate file via `SSL_CERT_FILE` environment variable

## References

- [DigiCert Trusted Root Authority Certificates](https://www.digicert.com/kb/digicert-root-certificates.htm)

## License

MIT
