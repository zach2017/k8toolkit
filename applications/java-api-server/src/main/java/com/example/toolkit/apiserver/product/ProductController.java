package com.example.toolkit.apiserver.product;

import java.math.BigDecimal;
import java.net.URI;
import java.util.List;

import jakarta.validation.Valid;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * The grocery endpoints. Who may call what is decided in
 * {@code SecurityConfig}; by the time a method here runs, the caller has
 * already been checked.
 */
@RestController
@RequestMapping("/api")
public class ProductController {

    /** A product with its price only. */
    public record Price(long id, String name, BigDecimal price) {
    }

    /** A product with its stock only. */
    public record StockLine(long id, String name, int quantity) {
    }

    /** The stock of the whole store. */
    public record Inventory(int products, int totalQuantity, List<StockLine> items) {
    }

    private final ProductStore store;

    public ProductController(ProductStore store) {
        this.store = store;
    }

    @GetMapping("/products")
    public List<Product> products() {
        return store.all();
    }

    @GetMapping("/products/{id}")
    public Product product(@PathVariable("id") long id) {
        return store.find(id).orElseThrow(() -> new ProductNotFoundException(id));
    }

    @GetMapping("/prices")
    public List<Price> prices() {
        return store.all().stream().map(p -> new Price(p.id(), p.name(), p.price())).toList();
    }

    @GetMapping("/inventory")
    public Inventory inventory() {
        List<StockLine> lines = store.all().stream().map(p -> new StockLine(p.id(), p.name(), p.quantity())).toList();
        int total = lines.stream().mapToInt(StockLine::quantity).sum();
        return new Inventory(lines.size(), total, lines);
    }

    @PostMapping("/products")
    public ResponseEntity<Product> create(@Valid @RequestBody ProductRequest request) {
        Product created = store.create(request);
        return ResponseEntity.created(URI.create("/api/products/" + created.id())).body(created);
    }

    @PutMapping("/products/{id}")
    public Product update(@PathVariable("id") long id, @Valid @RequestBody ProductRequest request) {
        return store.update(id, request).orElseThrow(() -> new ProductNotFoundException(id));
    }

    @DeleteMapping("/products/{id}")
    public ResponseEntity<Void> delete(@PathVariable("id") long id) {
        if (!store.delete(id)) {
            throw new ProductNotFoundException(id);
        }
        return ResponseEntity.noContent().build();
    }
}
