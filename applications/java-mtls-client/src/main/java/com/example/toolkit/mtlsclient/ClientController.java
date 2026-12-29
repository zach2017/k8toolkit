package com.example.toolkit.mtlsclient;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Endpoints that start the demonstrations. They are plain HTTP and meant to
 * be called from inside the cluster (the toolkit script test-java-mtls does it).
 * Status of each endpoint: 200 = the outcome is the one a correct setup must
 * show, 502 = it is not.
 */
@RestController
public class ClientController {

    private final MtlsCaller caller;

    public ClientController(MtlsCaller caller) {
        this.caller = caller;
    }

    @GetMapping("/")
    public Map<String, Object> about() {
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("application", "java-mtls-client");
        answer.put("what", "Calls java-mtls-server over HTTPS with a client certificate (mutual TLS done by the application).");
        answer.put("endpoints", List.of(
                "GET /call                        the normal call - must work",
                "GET /call/no-client-certificate  without a client certificate - must be refused",
                "GET /call/untrusted-server       without trust in the demonstration CA - must be refused",
                "GET /call/wrong-host-name        server addressed by IP instead of its name - must be refused",
                "GET /call/all                    all four, with a summary"));
        return answer;
    }

    @GetMapping("/call")
    public ResponseEntity<CallReport> mutual() {
        return answer(caller.call(MtlsCaller.Mode.MUTUAL));
    }

    @GetMapping("/call/no-client-certificate")
    public ResponseEntity<CallReport> noClientCertificate() {
        return answer(caller.call(MtlsCaller.Mode.NO_CLIENT_CERTIFICATE));
    }

    @GetMapping("/call/untrusted-server")
    public ResponseEntity<CallReport> untrustedServer() {
        return answer(caller.call(MtlsCaller.Mode.UNTRUSTED_SERVER));
    }

    @GetMapping("/call/wrong-host-name")
    public ResponseEntity<CallReport> wrongHostName() {
        return answer(caller.call(MtlsCaller.Mode.WRONG_HOST_NAME));
    }

    @GetMapping("/call/all")
    public ResponseEntity<Map<String, Object>> all() {
        List<CallReport> reports = new ArrayList<>();
        boolean allAsExpected = true;
        for (MtlsCaller.Mode mode : MtlsCaller.Mode.values()) {
            CallReport report = caller.call(mode);
            reports.add(report);
            allAsExpected &= report.asExpected();
        }
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("allAsExpected", allAsExpected);
        answer.put("reports", reports);
        return ResponseEntity.status(allAsExpected ? 200 : 502).body(answer);
    }

    private static ResponseEntity<CallReport> answer(CallReport report) {
        return ResponseEntity.status(report.asExpected() ? 200 : 502).body(report);
    }
}
