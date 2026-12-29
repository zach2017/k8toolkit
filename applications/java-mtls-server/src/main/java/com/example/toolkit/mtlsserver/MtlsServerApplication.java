package com.example.toolkit.mtlsserver;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-mtls-server: an HTTPS server that asks every caller for a certificate.
 *
 * <p>Ordinary HTTPS is a shop that shows its business licence to the
 * customer. Mutual TLS is a bank vault: the bank shows its licence AND the
 * visitor must show an ID card that the bank's own office issued. Two
 * checks happen here:</p>
 * <ol>
 *   <li>the TLS layer accepts only certificates signed by the trusted CA
 *       (is the ID card genuine?)</li>
 *   <li>the application compares the name in the certificate with its guest
 *       list (is this visitor expected?)</li>
 * </ol>
 * <p>This is mutual TLS done by the APPLICATION. Istio's mutual TLS does the
 * same job in the sidecar without any code; this application shows what is
 * needed when no mesh is there to do it.</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class MtlsServerApplication {

    public static void main(String[] args) {
        SpringApplication.run(MtlsServerApplication.class, args);
    }
}
