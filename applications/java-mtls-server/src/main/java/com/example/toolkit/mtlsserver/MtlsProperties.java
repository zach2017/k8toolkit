package com.example.toolkit.mtlsserver;

import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Settings of the certificate check (prefix {@code app.mtls}).
 *
 * @param allowedClients the guest list: common names (CN) of the client certificates that may call
 */
@ConfigurationProperties(prefix = "app.mtls")
public record MtlsProperties(List<String> allowedClients) {

    public boolean allows(String commonName) {
        return allowedClients != null && allowedClients.contains(commonName);
    }
}
