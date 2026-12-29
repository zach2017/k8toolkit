package com.example.toolkit.apiserver.security;

import java.io.IOException;

import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import org.springframework.http.MediaType;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.oauth2.server.resource.web.BearerTokenAuthenticationEntryPoint;
import org.springframework.security.oauth2.server.resource.web.access.BearerTokenAccessDeniedHandler;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.access.AccessDeniedHandler;
import org.springframework.stereotype.Component;

/**
 * Answers "no" the way an API should: with a status code and a short JSON
 * text, never with a redirect to an HTML login page.
 *
 * <ul>
 *   <li>401 Unauthorized - no token, or the token is not valid (who are you?)</li>
 *   <li>403 Forbidden - the token is fine, but it does not allow this (you may not)</li>
 * </ul>
 * <p>The standard {@code WWW-Authenticate} header is kept, so that OAuth
 * clients still learn the exact reason.</p>
 */
@Component
public class JsonSecurityErrors implements AuthenticationEntryPoint, AccessDeniedHandler {

    private final BearerTokenAuthenticationEntryPoint bearerEntryPoint = new BearerTokenAuthenticationEntryPoint();
    private final BearerTokenAccessDeniedHandler bearerAccessDenied = new BearerTokenAccessDeniedHandler();

    @Override
    public void commence(HttpServletRequest request, HttpServletResponse response, AuthenticationException exception)
            throws IOException, ServletException {
        bearerEntryPoint.commence(request, response, exception);
        write(response, "unauthorized",
                "A valid access token is required. Send it as: Authorization: Bearer TOKEN");
    }

    @Override
    public void handle(HttpServletRequest request, HttpServletResponse response, AccessDeniedException exception)
            throws IOException, ServletException {
        bearerAccessDenied.handle(request, response, exception);
        write(response, "forbidden",
                "The access token is valid, but it does not carry a role or scope that allows this request.");
    }

    // Both texts are fixed, so they can be written without a JSON library.
    private static void write(HttpServletResponse response, String error, String message) throws IOException {
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding("UTF-8");
        response.getWriter().write("{\"status\":" + response.getStatus() + ",\"error\":\"" + error
                + "\",\"message\":\"" + message + "\"}");
    }
}
