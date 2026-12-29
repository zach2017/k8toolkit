// Kubernetes Platform Toolkit - small page helpers. No libraries, no network
// calls to other sites. Works without JavaScript too: these are extras.
(function () {
  "use strict";

  // ---- light / dark mode ---------------------------------------------------
  // The page follows the operating system by default. The button remembers a
  // different choice in this browser only.
  var KEY = "toolkit-theme";
  var root = document.documentElement;
  function stored() { try { return window.localStorage.getItem(KEY); } catch (e) { return null; } }
  function store(value) { try { window.localStorage.setItem(KEY, value); } catch (e) { /* private mode */ } }
  function current() {
    var chosen = root.getAttribute("data-theme");
    if (chosen) { return chosen; }
    return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
  }
  var saved = stored();
  if (saved === "light" || saved === "dark") { root.setAttribute("data-theme", saved); }
  document.addEventListener("DOMContentLoaded", function () {
    var button = document.getElementById("theme-toggle");
    if (!button) { return; }
    function label() { button.textContent = current() === "dark" ? "Light mode" : "Dark mode"; }
    label();
    button.addEventListener("click", function () {
      var next = current() === "dark" ? "light" : "dark";
      root.setAttribute("data-theme", next);
      store(next);
      label();
    });
  });

  // ---- session expiration warning -------------------------------------------
  // The server writes the session length (seconds) into <body data-session-seconds>.
  // Two minutes before the end a banner appears. "Stay signed in" asks the
  // server to keep the session alive.
  document.addEventListener("DOMContentLoaded", function () {
    var total = parseInt(document.body.getAttribute("data-session-seconds") || "0", 10);
    var banner = document.getElementById("session-warning");
    if (!total || !banner) { return; }
    var warnBefore = Math.min(120, Math.floor(total / 2));
    var left = total;
    var text = document.getElementById("session-warning-text");
    var stay = document.getElementById("session-stay");
    function show() {
      if (left <= 0) {
        text.textContent = "Your session has ended. Sign in again to continue.";
        if (stay) { stay.hidden = true; }
        banner.hidden = false;
        return;
      }
      if (left <= warnBefore) {
        var minutes = Math.floor(left / 60), seconds = left % 60;
        text.textContent = "You will be signed out in " + (minutes > 0 ? minutes + " min " : "") + seconds + " s because of inactivity.";
        banner.hidden = false;
      } else {
        banner.hidden = true;
      }
    }
    window.setInterval(function () { left -= 1; show(); }, 1000);
    if (stay) {
      stay.addEventListener("click", function () {
        fetch(stay.getAttribute("data-url"), { credentials: "same-origin", headers: { "Accept": "application/json" } })
          .then(function (response) { if (response.ok) { left = total; show(); } else { window.location.reload(); } })
          .catch(function () { window.location.reload(); });
      });
    }
  });
})();
