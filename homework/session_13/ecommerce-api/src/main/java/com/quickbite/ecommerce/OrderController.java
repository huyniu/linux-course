package com.quickbite.ecommerce;

import java.util.Map;
import java.util.concurrent.atomic.AtomicLong;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;

@RestController
@RequestMapping("/api/orders")
public class OrderController {

    private final AtomicLong nextId = new AtomicLong(1);
    private final Counter ordersPlaced;

    public OrderController(MeterRegistry registry) {
        // Metric nghiep vu tuy chinh, Prometheus doc ra la ecommerce_orders_placed_total
        this.ordersPlaced = Counter.builder("ecommerce.orders.placed")
                .description("So don hang da tao")
                .register(registry);
    }

    @PostMapping
    public Map<String, Object> create() {
        ordersPlaced.increment();
        return Map.of("id", nextId.getAndIncrement(), "status", "CREATED");
    }

    @GetMapping
    public Map<String, Object> summary() {
        return Map.of("created", (long) ordersPlaced.count());
    }
}
