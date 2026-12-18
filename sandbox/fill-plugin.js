/* "Fill with AI" for the Swagger UI of the S++ credit-card sandbox.
 * Not a fork: this file is injected into the stock Swagger UI page (nginx sub_filter) and talks to the running UI through
 * window.ui.getSystem() (the same actions the UI's own input fields use), with a plain DOM fallback.
 *
 * What it does: next to "Try it out" of every operation that takes a JSON request body it adds a "Fill with AI" button.
 * A click asks POST /api/fill {operationId, method, path} (same origin, proxied by nginx to the chat gateway) and puts the
 * returned body (and path parameters) into the editor. A small badge says where the values came from:
 *   "AI"       a local Qwen model chose the values, the gateway validated them against the schema
 *   "example"  deterministic schema-driven example (model busy / unavailable / rate limited); never an error
 * Config: data-turnstile-sitekey="..." on the script tag turns on the Cloudflare Turnstile token (public deployment).
 * Swagger UI 5.x. No dependencies. Synthetic sandbox data only. Apache-2.0.
 */
(function () {
  "use strict";
  var API = "/api/fill";
  var me = document.currentScript;
  var SITEKEY = (me && me.getAttribute("data-turnstile-sitekey")) || "";

  var css = ".fill-ai-btn{margin-left:8px;padding:5px 12px;border-radius:4px;border:2px solid #7e57c2;background:transparent;color:#7e57c2;" +
    "font-weight:700;font-size:14px;cursor:pointer;font-family:inherit}.fill-ai-btn:hover{background:#7e57c2;color:#fff}" +
    ".fill-ai-btn[disabled]{opacity:.6;cursor:wait}.fill-ai-badge{margin-left:8px;padding:2px 8px;border-radius:10px;font-size:12px;" +
    "font-weight:700;color:#fff}.fill-ai-badge.ai{background:#2e7d32}.fill-ai-badge.example{background:#757575}" +
    ".fill-ai-badge.error{background:#c62828}";
  var st = document.createElement("style");
  st.textContent = css;
  document.head.appendChild(st);

  // ---- Turnstile (only when a site key is configured)
  var tsLoad = null;
  function loadTurnstile() {
    if (!tsLoad) {
      tsLoad = new Promise(function (res) {
        if (window.turnstile) return res();
        var s = document.createElement("script");
        s.src = "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit";
        s.async = true;
        s.onload = function () { res(); };
        s.onerror = function () { res(); };
        document.head.appendChild(s);
      });
    }
    return tsLoad;
  }
  function turnstileToken() {
    if (!SITEKEY) return Promise.resolve("");
    return loadTurnstile().then(function () {
      if (!window.turnstile) return "";
      return new Promise(function (res) {
        var box = document.createElement("div");
        box.style.cssText = "position:fixed;right:8px;bottom:8px;z-index:9999";
        document.body.appendChild(box);
        var id, done = false;
        function finish(t) {
          if (done) return;
          done = true;
          try { window.turnstile.remove(id); } catch (e) { /* ignore */ }
          box.remove();
          res(t || "");
        }
        try {
          id = window.turnstile.render(box, { sitekey: SITEKEY, execution: "execute", appearance: "interaction-only",
            callback: finish, "error-callback": function () { finish(""); } });
          window.turnstile.execute(id);
        } catch (e) { finish(""); }
        setTimeout(function () { finish(""); }, 10000);
      });
    });
  }

  // ---- spec access
  function system() { return window.ui && window.ui.getSystem ? window.ui.getSystem() : null; }
  function specJson() {
    var s = system();
    try { var j = s.specSelectors.specJson(); return j && j.toJS ? j.toJS() : j; } catch (e) { return null; }
  }
  function findOp(spec, operationId) {
    if (!spec || !spec.paths) return null;
    for (var p in spec.paths) {
      for (var m in spec.paths[p]) {
        var op = spec.paths[p][m];
        if (op && op.operationId === operationId) return { path: p, method: m, op: op };
      }
    }
    return null;
  }
  function operationIdOf(block) {           // id="operations-<tag>-<operationId>"
    var rest = (block.id || "").replace(/^operations-/, ""), i = rest.indexOf("-");
    while (i >= 0) {
      var cand = rest.slice(i + 1);
      if (findOp(specJson(), cand)) return cand;
      i = rest.indexOf("-", i + 1);
    }
    return null;
  }

  // ---- put values into the UI
  function setNative(el, value) {
    var proto = el.tagName === "TEXTAREA" ? window.HTMLTextAreaElement.prototype : window.HTMLInputElement.prototype;
    Object.getOwnPropertyDescriptor(proto, "value").set.call(el, value);
    el.dispatchEvent(new Event("input", { bubbles: true }));
    el.dispatchEvent(new Event("change", { bubbles: true }));
  }
  function ensureTryOut(block) {
    var b = block.querySelector(".try-out__btn:not(.cancel):not(.reset)");
    if (b && !b.classList.contains("cancel")) b.click();       // "Try it out" -> editable
  }
  function applyFill(block, found, data) {
    var s = system(), json = JSON.stringify(data.body, null, 2), pm = [found.path, found.method.toLowerCase()];
    ensureTryOut(block);
    setTimeout(function () {
      var ok = false;
      try {
        s.oas3Actions.setRequestBodyValue({ value: json, pathMethod: pm });
        ok = true;
      } catch (e) { /* fall through to the DOM */ }
      var ta = block.querySelector("textarea.body-param__text");
      if (ta && (!ok || ta.value !== json)) setNative(ta, json);
      var pp = data.pathParams || {};
      Object.keys(pp).forEach(function (k) {
        try {                                      // the action wants the UI's own (immutable) parameter object
          var list = s.specSelectors.specJsonWithResolvedSubtrees().getIn(["paths", found.path, found.method, "parameters"]);
          var prm = list && list.find(function (x) { return x.get("name") === k && x.get("in") === "path"; });
          if (prm) s.specActions.changeParamByIdentity(pm, prm, String(pp[k]), false);
        } catch (e) { /* DOM below */ }
      });
      setTimeout(function () {                 // whatever the action did, make sure the visible input carries the value
        Object.keys(pp).forEach(function (k) {
          var inp = block.querySelector('.parameters input[placeholder="' + k + '"], .parameters input[placeholder="' + k + ' - ' + '"]');
          if (!inp) {
            var rows = block.querySelectorAll(".parameters tr[data-param-name]");
            rows.forEach(function (r) { if (r.getAttribute("data-param-name") === k) inp = r.querySelector("input"); });
          }
          if (inp && inp.value !== String(pp[k])) setNative(inp, String(pp[k]));
        });
      }, 120);
    }, 60);
  }

  // ---- button
  function badge(btn, text, cls, title) {
    var old = btn.parentNode.querySelector(".fill-ai-badge");
    if (old) old.remove();
    var b = document.createElement("span");
    b.className = "fill-ai-badge " + cls;
    b.textContent = text;
    b.title = title || "";
    btn.after(b);
  }
  function onClick(block, btn) {
    var opId = operationIdOf(block), found = opId && findOp(specJson(), opId);
    if (!found) return badge(btn, "n/a", "error", "operation not found in the loaded spec");
    btn.disabled = true;
    var label = btn.textContent;
    btn.textContent = "Filling...";
    turnstileToken().then(function (tok) {
      var h = { "Content-Type": "application/json" };
      if (tok) h["X-Turnstile-Token"] = tok;
      return fetch(API, { method: "POST", headers: h, body: JSON.stringify({ operationId: opId, method: found.method, path: found.path }) });
    }).then(function (r) {
      if (r.status === 429) throw new Error("rate");
      if (!r.ok) throw new Error("http " + r.status);
      return r.json();
    }).then(function (data) {
      applyFill(block, found, data);
      if (data.source === "ai") badge(btn, "AI", "ai", "Values chosen by a local language model and checked against the request schema. Synthetic data only.");
      else badge(btn, "example", "example", "Schema-driven example built from the sandbox's demo records (the model was busy, unavailable or rate limited)." + (data.reason ? " Reason: " + data.reason : ""));
    }).catch(function (e) {
      badge(btn, e.message === "rate" ? "slow down" : "unavailable", "error",
        e.message === "rate" ? "Too many fill requests, wait a minute." : "The fill service could not be reached; type the body by hand or use the example shown in the schema.");
    }).then(function () {
      btn.disabled = false;
      btn.textContent = label;
    });
  }
  function decorate(block) {
    if (block.querySelector(".fill-ai-btn")) return;
    var host = block.querySelector(".opblock-section-header .try-out") || block.querySelector(".opblock-section-request-body .opblock-section-header");
    if (!host || !block.querySelector(".opblock-body")) return;
    var opId = operationIdOf(block), found = opId && findOp(specJson(), opId);
    if (!found || !found.op.requestBody) return;
    var btn = document.createElement("button");
    btn.type = "button";
    btn.className = "fill-ai-btn";
    btn.textContent = "Fill with AI";
    btn.title = "Fill the request body with realistic synthetic values that point at the sandbox's demo records";
    btn.addEventListener("click", function (ev) { ev.stopPropagation(); onClick(block, btn); });
    host.appendChild(btn);
  }
  var pending = false;
  function scan() {
    pending = false;
    if (!system() || !specJson()) return setTimeout(schedule, 400);
    document.querySelectorAll(".opblock.is-open").forEach(decorate);
  }
  function schedule() { if (!pending) { pending = true; setTimeout(scan, 80); } }
  new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
  schedule();
})();
