package com.example.toolkit.webclient.api;

/**
 * The outcome of one call to the API: either data, or a status and a text a
 * person can understand.
 *
 * @param ok      the call worked
 * @param status  HTTP status (0 when the API could not be reached at all)
 * @param data    the answer (null when the call failed)
 * @param message explanation for the page (null when the call worked)
 */
public record ApiResult<T>(boolean ok, int status, T data, String message) {

    public static <T> ApiResult<T> success(int status, T data) {
        return new ApiResult<>(true, status, data, null);
    }

    public static <T> ApiResult<T> failure(int status, String message) {
        return new ApiResult<>(false, status, null, message);
    }
}
