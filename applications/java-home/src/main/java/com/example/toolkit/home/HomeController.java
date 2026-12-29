package com.example.toolkit.home;

import jakarta.servlet.http.HttpServletRequest;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

/** Shows the landing page. */
@Controller
public class HomeController {

    private static final int MAX_NAME_LENGTH = 100;

    private final HomeProperties properties;

    public HomeController(HomeProperties properties) {
        this.properties = properties;
    }

    @GetMapping("/")
    public String home(Model model, HttpServletRequest request) {
        model.addAttribute("links", properties);
        model.addAttribute("gatewayUser", gatewayUser(request));
        return "index";
    }

    /**
     * The landing page itself never signs anybody in. When single sign-on runs
     * at the gateway (OAuth2 Proxy), the gateway can pass the user name in a
     * request header. It is shown only when that is switched on, because a
     * header is trustworthy only if the gateway removes copies sent by browsers.
     */
    private String gatewayUser(HttpServletRequest request) {
        if (!properties.showGatewayUser()) {
            return null;
        }
        String name = request.getHeader(properties.gatewayUserHeader());
        if (name == null || name.isBlank() || name.length() > MAX_NAME_LENGTH) {
            return null;
        }
        return name.strip();
    }
}
