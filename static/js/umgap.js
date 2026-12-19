/* UMGAP web — perilaku kecil untuk kerangka halaman. Tanpa dependensi. */
(function () {
  "use strict";
  var root = document.documentElement;
  var sprite = (document.currentScript && document.currentScript.dataset.sprite) || "/static/img/icons.svg";

  /* Ikon untuk HTML yang dibuat lewat JavaScript: U.icon("check") */
  window.U = {
    icon: function (name, cls) {
      return '<svg class="i ' + (cls || "") + '" aria-hidden="true"><use href="' + sprite + "#" + name + '"></use></svg>';
    },
  };

  /* Amankan teks sebelum disisipkan ke HTML */
  window.U.esc = function (s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  };

  /* Menu samping: drawer di HP, rail yang melebar di tablet */
  var side = document.getElementById("sidebar");
  var lastFocus = null;
  function setDrawer(open) {
    root.classList.toggle("drawer-open", open);
    document.querySelectorAll("[data-menu-toggle]").forEach(function (b) { b.setAttribute("aria-expanded", String(open)); });
    if (open) {
      lastFocus = document.activeElement;
      var first = side && side.querySelector(".side-link");
      if (first) first.focus({ preventScroll: true });
    } else if (lastFocus) {
      lastFocus.focus({ preventScroll: true });
      lastFocus = null;
    }
  }
  if (side) {
    document.querySelectorAll("[data-menu-toggle]").forEach(function (b) {
      b.addEventListener("click", function () { setDrawer(!root.classList.contains("drawer-open")); });
    });
    document.querySelectorAll("[data-menu-close]").forEach(function (b) {
      b.addEventListener("click", function () { setDrawer(false); });
    });
    document.addEventListener("keydown", function (e) {
      if (e.key === "Escape" && root.classList.contains("drawer-open")) setDrawer(false);
    });
    var active = side.querySelector(".side-link.is-active");
    var nav = side.querySelector(".side-nav");
    if (active && nav && active.offsetTop > nav.clientHeight - 60) nav.scrollTop = active.offsetTop - nav.clientHeight / 2;
  }

  /* Modal sederhana: data-modal-open="id", data-modal-close, klik latar, Esc */
  function setModal(m, open) {
    if (!m) return;
    m.classList.toggle("open", open);
    m.setAttribute("aria-hidden", String(!open));
    document.body.style.overflow = open ? "hidden" : "";
    m.dispatchEvent(new CustomEvent(open ? "modal:open" : "modal:close"));
  }
  window.U.openModal = function (id) { setModal(document.getElementById(id), true); };
  window.U.closeModal = function (id) { setModal(document.getElementById(id), false); };
  document.addEventListener("click", function (e) {
    var o = e.target.closest("[data-modal-open]");
    if (o) return setModal(document.getElementById(o.getAttribute("data-modal-open")), true);
    var c = e.target.closest("[data-modal-close]");
    if (c) return setModal(c.closest(".modal"), false);
    if (e.target.matches(".modal[data-auto]")) setModal(e.target, false);
  });
  document.addEventListener("keydown", function (e) {
    if (e.key === "Escape") setModal(document.querySelector(".modal[data-auto].open"), false);
  });

  /* Geser deretan tab supaya tab yang aktif terlihat penuh di HP */
  window.U.showTab = function (b) {
    var p = b.parentNode, a = b.getBoundingClientRect(), c = p.getBoundingClientRect();
    p.scrollLeft += a.left - c.left - (c.width - a.width) / 2;
  };
  document.querySelectorAll(".tabs > .active, .tabs > .is-active, .tabs > .on").forEach(window.U.showTab);

  /* Tab di dalam halaman: .tabs[data-auto] berisi tombol data-tab="x", isi di .tab-panel[data-tab-panel="x"] */
  document.addEventListener("click", function (e) {
    var b = e.target.closest(".tabs[data-auto] [data-tab]");
    if (!b) return;
    var name = b.getAttribute("data-tab");
    window.U.showTab(b);
    b.closest(".tabs").querySelectorAll("[data-tab]").forEach(function (x) { x.classList.toggle("active", x === b); });
    document.querySelectorAll(".tab-panel").forEach(function (p) { p.classList.toggle("active", p.getAttribute("data-tab-panel") === name); });
  });

  /* Kartu form yang dilipat hanya di HP: tombol data-fold-toggle di dalam .fold-m */
  document.addEventListener("click", function (e) {
    var b = e.target.closest("[data-fold-toggle]");
    if (b) b.setAttribute("aria-expanded", String(b.closest(".fold-m").classList.toggle("open")));
  });

  /* Salin teks dan beri tanda di tombolnya: U.copy(teks, tombol) */
  window.U.copy = function (text, btn) {
    function done() {
      if (!btn || btn.dataset.busy) return;
      var old = btn.innerHTML;
      btn.dataset.busy = "1";
      btn.innerHTML = window.U.icon("check") + " Tersalin";
      setTimeout(function () { btn.innerHTML = old; delete btn.dataset.busy; }, 1600);
    }
    function fallback() {
      var ta = document.createElement("textarea");
      ta.value = text; ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select();
      try { document.execCommand("copy"); done(); } finally { ta.remove(); }
    }
    if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(text).then(done, fallback);
    else fallback();
  };

  /* Tabel yang berubah jadi kartu di HP: label tiap sel diambil dari judul kolom */
  function labelTables(scope) {
    (scope || document).querySelectorAll("table.table-cards").forEach(function (t) {
      var heads = Array.prototype.map.call(t.querySelectorAll("thead th"), function (th) { return th.textContent.trim(); });
      t.querySelectorAll("tbody tr, tfoot tr").forEach(function (tr) {
        var col = 0;
        Array.prototype.forEach.call(tr.children, function (td) {
          if (!td.hasAttribute("data-label")) td.setAttribute("data-label", td.colSpan > 1 ? "" : heads[col] || "");
          col += td.colSpan || 1;
        });
      });
    });
  }
  window.U.labelTables = labelTables;
  labelTables();
})();
