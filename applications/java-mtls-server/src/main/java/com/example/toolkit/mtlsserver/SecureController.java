package com.example.toolkit.mtlsserver;

import java.security.Principal;
import java.security.cert.CertificateParsingException;
import java.security.cert.X509Certificate;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import jakarta.servlet.http.HttpServletRequest;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** The protected demonstration endpoint. */
@RestController
public class SecureController {

    /** Standard Servlet attribute that holds the certificate chain the client presented. */
    private static final String CLIENT_CERTIFICATES = "jakarta.servlet.request.X509Certificate";

    /**
     * Greets the caller by the name in its certificate and shows what the
     * server learned from the certificate. Certificates are public
     * information; private keys never leave their owner.
     */
    @GetMapping("/api/secure/hello")
    public Map<String, Object> hello(Principal caller, HttpServletRequest request) {
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("message", "Hello " + caller.getName() + ", your client certificate was accepted.");
        answer.put("application", "java-mtls-server");
        answer.put("time", Instant.now().toString());
        answer.put("client", caller.getName());
        if (request.getAttribute(CLIENT_CERTIFICATES) instanceof X509Certificate[] chain && chain.length > 0) {
            X509Certificate certificate = chain[0];
            answer.put("subject", certificate.getSubjectX500Principal().getName());
            answer.put("issuer", certificate.getIssuerX500Principal().getName());
            answer.put("serialNumber", certificate.getSerialNumber().toString(16));
            answer.put("validUntil", certificate.getNotAfter().toInstant().toString());
            answer.put("alternativeNames", alternativeNames(certificate));
        }
        answer.put("tlsProtocol", request.getAttribute("org.apache.tomcat.util.net.secure_protocol_version"));
        return answer;
    }

    private static List<String> alternativeNames(X509Certificate certificate) {
        List<String> names = new ArrayList<>();
        try {
            if (certificate.getSubjectAlternativeNames() != null) {
                for (List<?> entry : certificate.getSubjectAlternativeNames()) {
                    if (entry.size() >= 2) {
                        names.add(String.valueOf(entry.get(1)));
                    }
                }
            }
        }
        catch (CertificateParsingException exception) {
            names.add("(not readable)");
        }
        return names;
    }
}
