/**
 * DigiCert Global Root G2 Compatibility Checker
 *
 * Verifies if the runtime environment's trust store contains DigiCert Global Root G2
 * in preparation for Salesforce's certificate migration starting February 5, 2026.
 */

import tls from 'tls';
import https from 'https';
import { X509Certificate } from 'crypto';

const G2_CERT_URL = 'https://cacerts.digicert.com/DigiCertGlobalRootG2.crt';

/**
 * Fetches the SHA256 fingerprint of DigiCert Global Root G2
 */
const fetchG2Fingerprint = () => {
  return new Promise((resolve, reject) => {
    https.get(G2_CERT_URL, (res) => {
      const chunks = [];
      res.on('data', (chunk) => chunks.push(chunk));
      res.on('end', () => {
        const der = Buffer.concat(chunks);
        const x509 = new X509Certificate(der);
        resolve(x509.fingerprint256);
      });
    }).on('error', reject);
  });
};

/**
 * Checks if DigiCert Global Root G2 is present in the trust store
 */
export const handler = async () => {
  const g2Fingerprint = await fetchG2Fingerprint();
  const rootCerts = tls.rootCertificates || [];

  const hasG2Root = rootCerts.some((cert) => {
    const x509 = new X509Certificate(cert);
    return x509.fingerprint256 === g2Fingerprint;
  });

  return {
    statusCode: 200,
    body: JSON.stringify({
      supported: hasG2Root,
      message: hasG2Root
        ? 'Supported: DigiCert Global Root G2 is present in the trust store'
        : 'Not supported: DigiCert Global Root G2 is not in the trust store. This may affect Salesforce connectivity.',
      checkedAt: new Date().toISOString(),
      runtime: `Node.js ${process.version}`,
    }),
  };
};

// CLI execution
const result = await handler();
console.log(JSON.stringify(JSON.parse(result.body), null, 2));
