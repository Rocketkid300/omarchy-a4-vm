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
          background: "#0d0d0c",
          primaryColor: "#1a1916",
          primaryTextColor: "#ebe6dc",
          primaryBorderColor: "#547e5c",
          secondaryColor: "#1d1511",
          secondaryTextColor: "#ebe6dc",
          secondaryBorderColor: "#d96b38",
          tertiaryColor: "#161614",
          lineColor: "#6b655c",
          textColor: "#ebe6dc",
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
