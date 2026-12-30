/* A4 LAB — minimal image lightbox + Mermaid dark-graphite theme */
(function () {
  "use strict";

  let overlay = null;
  let overlayImg = null;
  let overlayCap = null;

  function ensureLightbox() {
    if (overlay) return overlay;
    overlay = document.createElement("div");
    overlay.className = "a4-lightbox";
    overlay.setAttribute("role", "dialog");
    overlay.setAttribute("aria-modal", "true");
    overlay.setAttribute("aria-label", "Expanded figure preview");
    overlay.innerHTML =
      '<button type="button" class="a4-lightbox__close" aria-label="Close preview">ESC ×</button>' +
      '<img alt="" />' +
      '<div class="a4-lightbox__cap"></div>';
    document.body.appendChild(overlay);
    overlayImg = overlay.querySelector("img");
    overlayCap = overlay.querySelector(".a4-lightbox__cap");

    overlay.addEventListener("click", function (ev) {
      if (ev.target === overlay || ev.target === overlayImg || ev.target.classList.contains("a4-lightbox__close")) {
        closeLightbox();
      }
    });
    document.addEventListener("keydown", function (ev) {
      if (ev.key === "Escape") closeLightbox();
    });
    return overlay;
  }

  function openLightbox(img) {
    ensureLightbox();
    overlayImg.src = img.currentSrc || img.src;
    overlayImg.alt = img.alt || "";
    const fig = img.closest("figure");
    const cap = fig ? fig.querySelector("figcaption") : null;
    overlayCap.textContent = cap ? cap.textContent.trim() : img.alt || "";
    overlay.classList.add("is-open");
    document.body.style.overflow = "hidden";
  }

  function closeLightbox() {
    if (!overlay || !overlay.classList.contains("is-open")) return;
    overlay.classList.remove("is-open");
    overlayImg.src = "";
    document.body.style.overflow = "";
  }

  function bindZoomable() {
    const imgs = document.querySelectorAll(
      ".md-typeset img, .a4-plate img, .a4-strip img, .a4-diagram-plate img, .a4-shot img"
    );
    imgs.forEach(function (img) {
      if (img.dataset.a4ZoomBound) return;
      img.dataset.a4ZoomBound = "1";
      img.addEventListener("click", function (ev) {
        if (img.closest("a")) return;
        ev.preventDefault();
        openLightbox(img);
      });
    });
  }

  function configureMermaid() {
    if (window.mermaid && !window.__a4MermaidInit) {
      window.__a4MermaidInit = true;
      window.mermaid.initialize({
        startOnLoad: true,
        theme: "base",
        themeVariables: {
          background: "#111111",
          primaryColor: "#171717",
          primaryTextColor: "#ffffff",
          primaryBorderColor: "#98c666",
          secondaryColor: "#1e1e1e",
          secondaryTextColor: "#ffffff",
          secondaryBorderColor: "#98c666",
          tertiaryColor: "#0a0a0a",
          lineColor: "#777777",
          textColor: "#ffffff",
          fontFamily: "IBM Plex Mono, ui-monospace, monospace",
          fontSize: "12px"
        }
      });
    }
  }

  if (typeof document$ !== "undefined" && document$.subscribe) {
    document$.subscribe(function () {
      bindZoomable();
      configureMermaid();
    });
  } else {
    document.addEventListener("DOMContentLoaded", function () {
      bindZoomable();
      configureMermaid();
    });
  }
})();


/* ==========================================================================
   A4 LAB interactive laboratory components (no framework, keyboard-accessible)
   Data comes from real repo evidence: lab-data.js (logs, memmap, patch).
   ========================================================================== */
(function () {
  "use strict";
  function ready(fn) { if (document.readyState !== "loading") fn(); else document.addEventListener("DOMContentLoaded", fn); }

  function el(tag, cls, text) { const e = document.createElement(tag); if (cls) e.className = cls; if (text !== undefined) e.textContent = text; return e; }

  var PATCH_URL = null;
  function siteBase() {
    // derive base path from <link rel="stylesheet" href=".../stylesheets/a4lab.css">
    var links = document.querySelectorAll('link[rel="stylesheet"]');
    for (var i = 0; i < links.length; i++) {
      var h = links[i].getAttribute('href') || '';
      var idx = h.indexOf('stylesheets/a4lab.css');
      if (idx >= 0) return h.slice(0, idx);
    }
    return '';
  }

  /* ---------- Dual-target evidence panel ---------- */
  function initDual() {
    var root = document.getElementById('dual-target'); if (!root || !window.A4LAB) return;
    var tabs = root.querySelectorAll('.a4-dual__tab');
    var panels = root.querySelectorAll('.a4-dual__panel');
    tabs.forEach(function (tab) {
      tab.addEventListener('click', function () { select(tab.dataset.target); });
    });
    function select(id) {
      tabs.forEach(function (t) { var on = t.dataset.target === id; t.classList.toggle('a4-dual__tab--active', on); t.setAttribute('aria-selected', on ? 'true' : 'false'); });
      panels.forEach(function (p) { p.hidden = p.dataset.panel !== id; });
    }
    var d = A4LAB.targets;
    var pre = document.getElementById('dual-a4-serial');
    if (pre && d && d.a4) pre.textContent = d.a4.lines.join('\n');
    function ul(id, items) {
      var u = document.getElementById(id); if (!u) return; u.innerHTML = '';
      (items || []).forEach(function (it) {
        var li = el('li'); li.appendChild(el('span', 'a4-ds a4-ds--' + it[0].toLowerCase(), it[0])); li.appendChild(el('span', 'a4-ds__t', it[1])); u.appendChild(li);
      });
    }
    if (d) { ul('dual-a4-status', d.a4.status); ul('dual-virt-status', d.virt.status); }
  }

  /* ---------- UART console ---------- */
  function initUart() {
    var root = document.querySelector('[data-component="uart-console"]'); if (!root || !window.A4LAB || !A4LAB.uart) return;
    var log = document.getElementById('uart-log'); var annot = document.getElementById('uart-annot'); var legend = document.getElementById('uart-legend');
    var parts = [].concat(A4LAB.uart.entries, A4LAB.uart.tail);
    var byAnn = {};
    log.innerHTML = '';
    parts.forEach(function (e) {
      var li = el('li'); li.className = 'a4-uart__line';
      var txt = e.t;
      var m = txt.match(/^\[(\s*[0-9]+\.[0-9]+)\]\s?(.*)$/);
      if (m) {
        li.appendChild(el('span', 'a4-uart__ts', '[' + m[1] + ']'));
        li.appendChild(el('span', 'a4-uart__msg', m[2]));
      } else {
        li.appendChild(el('span', 'a4-uart__msg', txt));
      }
      if (e.a) {
        li.classList.add('a4-uart__line--ann');
        li.tabIndex = 0; li.dataset.a = e.a;
        if (!byAnn[e.a]) byAnn[e.a] = [];
        byAnn[e.a].push(txt);
        li.addEventListener('click', function () { showAnn(e.a); });
        li.addEventListener('keydown', function (ev) { if (ev.key === 'Enter' || ev.key === ' ') { ev.preventDefault(); showAnn(e.a); } });
      }
      log.appendChild(li);
    });
    function showAnn(k) {
      var a = A4LAB.annotations[k]; if (!a) return;
      log.querySelectorAll('.a4-uart__line--sel').forEach(function (n) { n.classList.remove('a4-uart__line--sel'); });
      log.querySelectorAll('[data-a="' + k + '"]').forEach(function (n) { n.classList.add('a4-uart__line--sel'); });
      annot.innerHTML = '';
      annot.appendChild(el('div', 'a4-uart__annot-h', a.t));
      annot.appendChild(el('p', 'a4-uart__annot-d', a.d));
      if (window.A4LAB && A4LAB.annotations) {
        var src = A4LAB.uart.source || 'logs/a4-serial-1.log';
        annot.appendChild(el('span', 'a4-uart__src', 'Evidence: ' + src));
      }
    }
    (legend || {}).innerHTML = '';
    if (legend) {
      Object.keys(A4LAB.annotations).forEach(function (k) {
        var b = el('button', 'a4-uart__chip', A4LAB.annotations[k].t); b.type = 'button';
        b.addEventListener('click', function () { showAnn(k); });
        legend.appendChild(b);
      });
    }
    // auto-select SoC line on load for immediate annotation context
    if (byAnn.soc) showAnn('soc');
  }

  /* ---------- Memory map ---------- */
  function hex(s) { return parseInt(s, 16); }
  function initMemmap() {
    var root = document.querySelector('[data-component="memory-map"]'); if (!root || !window.A4LAB || !A4LAB.memmap) return;
    var strip = document.getElementById('mm-strip'); var detail = document.getElementById('mm-detail');
    var regions = A4LAB.memmap.slice();
    // layout: schematic hybrid ordering (sort by start address, but ensure overlap block is visible)
    regions.sort(function (a, b) { return hex(a.s) - hex(b.s); });
    strip.innerHTML = '';
    var sel = null;
    function show(r) {
      sel = r;
      strip.querySelectorAll('.a4-mm__seg').forEach(function (s) { s.classList.toggle('is-on', s.dataset.k === r.k); s.setAttribute('aria-pressed', s === sel ? 'true' : 'false'); });
      detail.innerHTML = '';
      var h = el('div', 'a4-mm__dhead');
      h.appendChild(el('span', 'a4-mm__dk a4-mm__dk--' + r.kind, r.kind.toUpperCase()));
      h.appendChild(el('h3', 'a4-mm__dname', r.n));
      detail.appendChild(h);
      var grid = el('dl', 'a4-mm__dgrid');
      [['Range', r.s + ' – ' + r.e], ['Size', r.size], ['Status', r.kind], ['Source', r.src]].forEach(function (p) {
        var dt = el('dt', '', p[0]); var dd = el('dd', '', p[1]); grid.appendChild(dt); grid.appendChild(dd);
      });
      detail.appendChild(grid);
      detail.appendChild(el('p', 'a4-mm__ddesc', r.d));
    }
    // seg weight: make small regions have min width; huge spaces compressed
    regions.forEach(function (r) {
      var b = el('button', 'a4-mm__seg a4-mm__seg--' + r.kind);
      b.type = 'button'; b.dataset.k = r.k; b.title = r.n + ' ' + r.s;
      b.setAttribute('aria-label', r.n + ' ' + r.s + ' to ' + r.e);
      b.appendChild(el('span', 'a4-mm__seg-label', r.n.split(' ')[0]));
      b.addEventListener('click', function () { show(r); });
      b.addEventListener('mouseenter', function () { show(r); });
      strip.appendChild(b);
    });
    show(regions[0]);
  }

  /* ---------- Milestone explorer ---------- */
  function initMilestones() {
    var root = document.getElementById('milestone-explorer'); if (!root || !window.A4LAB) return;
    var detail = document.getElementById('milestone-detail');
    var cells = root.querySelectorAll('.a4-mcell');
    function show(id) {
      var m = (A4LAB.milestones || []).filter(function (x) { return x.id === id; })[0]; if (!m) return;
      cells.forEach(function (c) { c.classList.toggle('is-on', c.dataset.m === id); c.setAttribute('aria-pressed', c.dataset.m === id ? 'true' : 'false'); });
      detail.innerHTML = '';
      var head = el('div', 'a4-md__head');
      head.appendChild(el('span', 'a4-md__id', m.id));
      head.appendChild(el('h3', 'a4-md__title', m.title));
      head.appendChild(el('span', 'a4-st a4-st--' + (m.state === 'verified' ? 'ok' : m.state === 'partial' ? 'warn' : 'gap'), m.stateText));
      detail.appendChild(head);
      detail.appendChild(el('p', 'a4-md__sum', m.summary));
      function block(title, items, pre) {
        var b = el('div', 'a4-md__block'); b.appendChild(el('h4', '', title));
        if (pre) { var p = el('pre', 'a4-md__pre'); p.textContent = items; b.appendChild(p); }
        else { var u = el('ul', 'a4-md__list'); items.forEach(function (it) { u.appendChild(el('li', '', it)); }); b.appendChild(u); }
        detail.appendChild(b);
      }
      block('Implementation', m.impl);
      block('Reproduce', m.cmds.join('\n'), true);
      block('QEMU configuration', m.qemu, true);
      block('Files / evidence', m.files.concat(m.logs));
      block('Known failures / remaining', m.failures);
    }
    cells.forEach(function (c) {
      c.addEventListener('click', function () { show(c.dataset.m); });
    });
    show('M7');
  }

  /* ---------- Patch viewer ---------- */
  function renderPatch(text) {
    var code = document.querySelector('#patch-code code'); if (!code) return;
    code.innerHTML = '';
    var lines = text.split('\n');
    lines.forEach(function (ln) {
      var span = el('span', 'a4-pl');
      if (ln.indexOf('+++') === 0 || ln.indexOf('---') === 0) span.classList.add('a4-pl--file');
      else if (ln.indexOf('diff --git') === 0) span.classList.add('a4-pl--diff');
      else if (ln.indexOf('@@') === 0) span.classList.add('a4-pl--hunk');
      else if (ln[0] === '+') span.classList.add('a4-pl--add');
      else if (ln[0] === '-') span.classList.add('a4-pl--del');
      span.textContent = ln || ' ';
      code.appendChild(span);
      code.appendChild(document.createTextNode('\n'));
    });
  }
  function initPatch() {
    var code = document.getElementById('patch-code'); if (!code) return;
    var url = siteBase() + 'patches/qemu/ipad1-linux-loader.patch';
    // fetch patch (served by mkdocs out of docs/patches? we copy it into docs/patches)
    fetch(url).then(function (r) { if (!r.ok) throw new Error(r.status); return r.text(); }).then(function (t) { renderPatch(t); }).catch(function () {
      // fallback: render summary text if patch fetch fails
      renderPatch('diff --git a/hw/arm/ipad1.c b/hw/arm/ipad1.c\n--- a/hw/arm/ipad1.c\n+++ b/hw/arm/ipad1.c\n(see patches/qemu/ipad1-linux-loader.patch for full 230-line diff)\n');
    });
    var btn = document.getElementById('patch-copy');
    if (btn) btn.addEventListener('click', function () {
      var t = code.textContent;
      if (navigator.clipboard) navigator.clipboard.writeText(t).then(function () { btn.textContent = 'Copied'; setTimeout(function () { btn.textContent = 'Copy patch'; }, 1400); });
    });
  }

  ready(function () { initDual(); initUart(); initMemmap(); initMilestones(); initPatch(); });
})();

/* Editorial header search: placeholder + Cmd/Ctrl+K */
(function () {
  function initSearchHint() {
    var input = document.querySelector('.md-search__input');
    if (input && !input.dataset.a4Hint) {
      input.dataset.a4Hint = '1';
      input.setAttribute('placeholder', 'Search docs & errata...');
      var form = input.closest('.md-search__form');
      if (form && !form.querySelector('.md-search__kbd')) {
        var k = document.createElement('kbd');
        k.className = 'md-search__kbd';
        k.textContent = '\u2318K';
        form.appendChild(k);
      }
    }
  }
  document.addEventListener('keydown', function (e) {
    if ((e.metaKey || e.ctrlKey) && (e.key === 'k' || e.key === 'K')) {
      e.preventDefault();
      var i = document.querySelector('.md-search__input');
      if (i) { i.focus(); i.click(); }
    }
  });
  if (document.readyState !== 'loading') initSearchHint();
  else document.addEventListener('DOMContentLoaded', initSearchHint);
  if (typeof document$ !== 'undefined' && document$.subscribe) document$.subscribe(initSearchHint);
})();
