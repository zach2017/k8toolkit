package com.example.toolkit.admin.security;

import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.stereotype.Component;

/**
 * The visitor book: the most recent security events of this application.
 *
 * <p>Every event is also written to the log as one line starting with
 * {@code security-event}, so that a log collector can find it. The list in
 * memory is only for the demonstration page; it is lost when the pod
 * restarts and each pod has its own.</p>
 */
@Component
public class SecurityEvents {

    /** Kinds of events. */
    public enum Type {
        SIGN_IN, SIGN_IN_FAILED, ACCESS_DENIED, SIGN_OUT, EVENTS_CLEARED
    }

    /**
     * @param time   when it happened
     * @param type   what happened
     * @param user   who (may be "unknown")
     * @param detail the address or a short note
     */
    public record Event(Instant time, Type type, String user, String detail) {
    }

    private static final Logger log = LoggerFactory.getLogger(SecurityEvents.class);
    private static final int CAPACITY = 200;
    private static final int MAX_TEXT = 200;

    private final Deque<Event> events = new ArrayDeque<>();

    public void record(Type type, String user, String detail) {
        Event event = new Event(Instant.now(), type, clean(user), clean(detail));
        synchronized (events) {
            events.addFirst(event);
            while (events.size() > CAPACITY) {
                events.removeLast();
            }
        }
        log.info("security-event type={} user={} detail={}", event.type(), event.user(), event.detail());
    }

    /** Newest first. */
    public List<Event> recent() {
        synchronized (events) {
            return List.copyOf(events);
        }
    }

    public void clear() {
        synchronized (events) {
            events.clear();
        }
    }

    /**
     * Names and addresses come from requests. Line breaks are removed so that
     * nobody can forge extra log lines, and long values are cut.
     */
    static String clean(String value) {
        if (value == null || value.isBlank()) {
            return "unknown";
        }
        String oneLine = value.replaceAll("[\\r\\n\\t\\p{Cntrl}]", " ").strip();
        return oneLine.length() > MAX_TEXT ? oneLine.substring(0, MAX_TEXT) + "..." : oneLine;
    }
}
