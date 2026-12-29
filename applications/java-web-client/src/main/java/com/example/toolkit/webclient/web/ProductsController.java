package com.example.toolkit.webclient.web;

import java.math.BigDecimal;
import java.util.List;

import com.example.toolkit.webclient.api.ApiClient;
import com.example.toolkit.webclient.api.ApiResult;
import com.example.toolkit.webclient.api.Product;
import com.example.toolkit.webclient.security.LoginConfig;

import org.springframework.security.oauth2.client.OAuth2AuthorizedClient;
import org.springframework.security.oauth2.client.annotation.RegisteredOAuth2AuthorizedClient;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

/**
 * The products page: reads and changes the grocery list through the API.
 *
 * <p>{@code @RegisteredOAuth2AuthorizedClient} hands in the tokens of the
 * signed-in user. When the access token has expired, Spring Security first
 * gets a new one with the refresh token. The token is passed to the API and
 * never shown on a page.</p>
 */
@Controller
public class ProductsController {

    private final ApiClient api;

    public ProductsController(ApiClient api) {
        this.api = api;
    }

    @GetMapping("/products")
    public String list(@RegisteredOAuth2AuthorizedClient(LoginConfig.REGISTRATION_ID) OAuth2AuthorizedClient client,
            Model model) {
        ApiResult<List<Product>> result = api.products(client.getAccessToken().getTokenValue());
        model.addAttribute("apiOk", result.ok());
        model.addAttribute("apiMessage", result.message());
        model.addAttribute("products", result.ok() ? result.data() : List.of());
        return "products";
    }

    @PostMapping("/products")
    public String add(@RegisteredOAuth2AuthorizedClient(LoginConfig.REGISTRATION_ID) OAuth2AuthorizedClient client,
            @RequestParam("name") String name, @RequestParam("price") BigDecimal price,
            @RequestParam("quantity") int quantity, RedirectAttributes redirect) {
        ApiResult<Product> result = api.create(client.getAccessToken().getTokenValue(), name, price, quantity);
        flash(redirect, result.ok(), result.ok() ? "The product was added." : result.message());
        return "redirect:/products";
    }

    @PostMapping("/products/{id}/delete")
    public String delete(@RegisteredOAuth2AuthorizedClient(LoginConfig.REGISTRATION_ID) OAuth2AuthorizedClient client,
            @PathVariable("id") long id, RedirectAttributes redirect) {
        ApiResult<Void> result = api.delete(client.getAccessToken().getTokenValue(), id);
        flash(redirect, result.ok(), result.ok() ? "The product was deleted." : result.message());
        return "redirect:/products";
    }

    private static void flash(RedirectAttributes redirect, boolean ok, String text) {
        redirect.addFlashAttribute("flashKind", ok ? "ok" : "bad");
        redirect.addFlashAttribute("flashText", text);
    }
}
