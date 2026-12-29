package com.example.toolkit.serviceclient.api;

/**
 * A structured report of one call to the API: what was called, how it went,
 * how long it took and - when it failed - what to check. It never contains a
 * token or a secret.
 *
 * @param ok             the API answered with a 2xx status
 * @param target         method and address that was called
 * @param status         HTTP status of the last attempt (0 = no answer)
 * @param attempts       how many attempts were made
 * @param durationMillis total time in milliseconds
 * @param data           the answer of the API (null when the call failed)
 * @param error          short machine-readable reason (null when the call worked)
 * @param hint           what a person should check (null when the call worked)
 */
public record CallReport(boolean ok, String target, int status, int attempts, long durationMillis, Object data,
        String error, String hint) {
}
