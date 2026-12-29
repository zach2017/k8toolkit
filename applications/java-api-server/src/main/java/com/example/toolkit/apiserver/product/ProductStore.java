package com.example.toolkit.apiserver.product;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentSkipListMap;
import java.util.concurrent.atomic.AtomicLong;

import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;

import org.springframework.stereotype.Component;

/**
 * The shelf: products kept in memory.
 *
 * <p>A demonstration does not need a database. The data starts with milk,
 * bread and eggs and is forgotten when the pod restarts. Each pod has its own
 * copy, so run one replica if you want to see your changes reliably.</p>
 */
@Component
public class ProductStore {

    private final Map<Long, Product> products = new ConcurrentSkipListMap<>();
    private final AtomicLong sequence = new AtomicLong();
    private final MeterRegistry meters;

    public ProductStore(MeterRegistry meters) {
        this.meters = meters;
        add("Milk", new BigDecimal("3.49"), 20);
        add("Bread", new BigDecimal("2.25"), 50);
        add("Eggs", new BigDecimal("4.99"), 30);
        // Metric: grocery_products (how many products are on the shelf).
        Gauge.builder("grocery.products", products, Map::size)
            .description("Number of products in the store")
            .register(meters);
    }

    public List<Product> all() {
        return List.copyOf(products.values());
    }

    public Optional<Product> find(long id) {
        return Optional.ofNullable(products.get(id));
    }

    public Product create(ProductRequest request) {
        Product product = add(request.name().strip(), request.price(), request.quantity());
        count("create");
        return product;
    }

    public Optional<Product> update(long id, ProductRequest request) {
        Product changed = products.computeIfPresent(id,
                (key, old) -> new Product(key, request.name().strip(), request.price(), request.quantity()));
        if (changed != null) {
            count("update");
        }
        return Optional.ofNullable(changed);
    }

    public boolean delete(long id) {
        boolean removed = products.remove(id) != null;
        if (removed) {
            count("delete");
        }
        return removed;
    }

    private Product add(String name, BigDecimal price, int quantity) {
        long id = sequence.incrementAndGet();
        Product product = new Product(id, name, price, quantity);
        products.put(id, product);
        return product;
    }

    // Metric: grocery_product_changes_total{action="create|update|delete"}.
    private void count(String action) {
        meters.counter("grocery.product.changes", "action", action).increment();
    }
}
