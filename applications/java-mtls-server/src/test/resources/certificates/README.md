# Test certificates

Two self-signed certificates used by the tests to imitate a client certificate:

| File | Name in the certificate (CN) | Used for |
|---|---|---|
| `known-client.crt` | `java-mtls-client` | a client that is on the guest list |
| `unknown-client.crt` | `stranger` | a client with a genuine-looking certificate that is NOT on the list |

Only the certificates are here. Their private keys were deleted right after
the certificates were made; a certificate alone is public information and
cannot be used to sign in anywhere. They are valid until 2046.
