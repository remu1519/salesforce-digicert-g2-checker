import tls from 'tls';
import https from 'https';
import { X509Certificate } from 'crypto';

const G2_CERT_URL = 'https://cacerts.digicert.com/DigiCertGlobalRootG2.crt';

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

export const handler = async () => {
  const g2Fingerprint = await fetchG2Fingerprint();
  const rootCerts = tls.rootCertificates || [];
  const hasG2Root = rootCerts.some(cert => {
    const x509 = new X509Certificate(cert);
    return x509.fingerprint256 === g2Fingerprint;
  });

  return {
    statusCode: 200,
    body: JSON.stringify({
      supported: hasG2Root,
      message: hasG2Root
        ? '対応済み: G2ルート証明書が信頼ストアに含まれています'
        : '未対応: G2ルート証明書が信頼ストアにありません'
    })
  };
};

(async () => {
  const result = await handler();
  console.log(result);
})();
