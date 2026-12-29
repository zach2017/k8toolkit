package com.example.toolkit.mtlsclient;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-mtls-client: calls java-mtls-server over HTTPS and shows its own
 * certificate while doing so.
 *
 * <p>The visitor at the bank vault: he checks the bank's licence (is this
 * really the bank, and is the name on the licence the one I asked for?) and
 * shows his own ID card. This application also demonstrates on purpose what
 * happens when one of these steps is left out - every time the door must stay
 * closed.</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class MtlsClientApplication {

    public static void main(String[] args) {
        SpringApplication.run(MtlsClientApplication.class, args);
    }
}
