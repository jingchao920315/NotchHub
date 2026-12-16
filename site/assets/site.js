/* NotchHub 官网交互：明暗主题、导航描边、复制命令、滚动淡入、截图切换、灯箱预览 */
(function () {
  var root = document.documentElement;
  var THEME_KEY = "notchhub.theme";

  function applyTheme(mode) {
    if (mode === "system") root.removeAttribute("data-theme");
    else root.setAttribute("data-theme", mode);
    var isEn = document.documentElement.lang === "en";
    document.querySelectorAll("[data-theme-toggle]").forEach(function (btn) {
      btn.setAttribute("data-mode", mode);
      btn.setAttribute("aria-label", isEn
        ? (mode === "system" ? "Theme: System" : mode === "light" ? "Theme: Light" : "Theme: Dark")
        : (mode === "system" ? "主题：跟随系统" : mode === "light" ? "主题：浅色" : "主题：深色"));
    });
  }

  var saved = null;
  try { saved = localStorage.getItem(THEME_KEY); } catch (e) {}
  applyTheme(saved || "system");

  document.querySelectorAll("[data-theme-toggle]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var order = ["system", "light", "dark"];
      var cur = btn.getAttribute("data-mode") || "system";
      var next = order[(order.indexOf(cur) + 1) % order.length];
      applyTheme(next);
      try { localStorage.setItem(THEME_KEY, next); } catch (e) {}
    });
  });

  var nav = document.querySelector("nav");
  function onScroll() {
    if (!nav) return;
    nav.classList.toggle("scrolled", window.scrollY > 8);
  }
  onScroll();
  window.addEventListener("scroll", onScroll, { passive: true });

  document.querySelectorAll(".copy").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var text = btn.getAttribute("data-copy") || "";
      var done = function () {
        var old = btn.textContent;
        btn.textContent = document.documentElement.lang === "en" ? "Copied" : "已复制";
        setTimeout(function () { btn.textContent = old; }, 1600);
      };
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(done, done);
      } else {
        var ta = document.createElement("textarea");
        ta.value = text;
        document.body.appendChild(ta);
        ta.select();
        try { document.execCommand("copy"); } catch (e) {}
        document.body.removeChild(ta);
        done();
      }
    });
  });

  // 截图 Tab 切换
  document.querySelectorAll("[data-media-group]").forEach(function (card) {
    var tabs = card.querySelectorAll("[data-media-tab]");
    var panels = card.querySelectorAll("[data-media-panel]");
    tabs.forEach(function (tab) {
      tab.addEventListener("click", function () {
        var target = tab.getAttribute("data-media-tab");
        tabs.forEach(function (t) {
          var on = t === tab;
          t.classList.toggle("on", on);
          t.setAttribute("aria-selected", on ? "true" : "false");
        });
        panels.forEach(function (p) {
          p.hidden = p.getAttribute("data-media-panel") !== target;
        });
      });
    });
  });

  // 灯箱大图预览
  var lb = document.getElementById("lightbox");
  var lbImg = lb && lb.querySelector("img");
  var lbCap = lb && lb.querySelector(".lightbox-cap");
  var lbClose = lb && lb.querySelector(".lightbox-close");

  function openLightbox(src, alt) {
    if (!lb || !lbImg) return;
    lbImg.src = src;
    lbImg.alt = alt || "";
    if (lbCap) {
      lbCap.textContent = alt || "";
      lbCap.style.display = alt ? "block" : "none";
    }
    lb.hidden = false;
  }

  function closeLightbox() {
    if (!lb) return;
    lb.hidden = true;
    if (lbImg) lbImg.removeAttribute("src");
  }

  document.querySelectorAll("img[data-zoom]").forEach(function (img) {
    img.addEventListener("click", function () {
      openLightbox(img.currentSrc || img.src, img.getAttribute("alt"));
    });
  });

  if (lb) {
    lb.addEventListener("click", function (e) {
      if (e.target === lb || e.target === lbClose) closeLightbox();
    });
  }
  document.addEventListener("keydown", function (e) {
    if (e.key === "Escape" && lb && !lb.hidden) closeLightbox();
  });

  var items = document.querySelectorAll(".reveal");
  if ("IntersectionObserver" in window) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add("in");
          io.unobserve(entry.target);
        }
      });
    }, { rootMargin: "0px 0px -8% 0px", threshold: 0.08 });
    items.forEach(function (el) { io.observe(el); });
  } else {
    items.forEach(function (el) { el.classList.add("in"); });
  }
})();
