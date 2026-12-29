package com.example.toolkit.mtlsclient;

/**
 * What happened in one demonstration call.
 *
 * @param demonstration  which demonstration ran
 * @param target         the address that was called
 * @param expectSuccess  true for the normal call, false for the controlled failures
 * @param connected      an HTTP answer arrived
 * @param asExpected     the outcome is the one a correct setup must show
 * @param status         HTTP status (0 = no HTTP answer)
 * @param durationMillis time in milliseconds
 * @param answer         the body of the answer (null without one)
 * @param error          the technical reason when no answer arrived
 * @param explanation    what the outcome means, in plain words
 */
public record CallReport(String demonstration, String target, boolean expectSuccess, boolean connected,
        boolean asExpected, int status, long durationMillis, String answer, String error, String explanation) {
}
