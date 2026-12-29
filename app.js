(() => {
  "use strict";

  function wireTabGroup(groupEl) {
    const tabs = Array.from(groupEl.querySelectorAll('[role="tab"]'));
    if (!tabs.length) return;

    function activate(tab) {
      tabs.forEach((btn) => {
        const selected = btn === tab;
        btn.setAttribute("aria-selected", selected ? "true" : "false");
        btn.setAttribute("tabindex", selected ? "0" : "-1");
        const panelId = btn.getAttribute("aria-controls");
        const panel = panelId ? document.getElementById(panelId) : null;
        if (panel) panel.hidden = !selected;
      });
    }

    tabs.forEach((btn, idx) => {
      btn.addEventListener("click", () => activate(btn));
      btn.addEventListener("keydown", (event) => {
        let nextIdx = idx;
        if (event.key === "ArrowRight") nextIdx = (idx + 1) % tabs.length;
        else if (event.key === "ArrowLeft") nextIdx = (idx - 1 + tabs.length) % tabs.length;
        else if (event.key === "Home") nextIdx = 0;
        else if (event.key === "End") nextIdx = tabs.length - 1;
        else return;
        event.preventDefault();
        activate(tabs[nextIdx]);
        tabs[nextIdx].focus();
      });
    });
  }

  async function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) {
      await navigator.clipboard.writeText(text);
      return true;
    }
    const ta = document.createElement("textarea");
    ta.value = text;
    ta.setAttribute("readonly", "");
    ta.style.position = "fixed";
    ta.style.left = "-9999px";
    document.body.appendChild(ta);
    ta.select();
    let ok = false;
    try {
      ok = document.execCommand("copy");
    } finally {
      document.body.removeChild(ta);
    }
    return ok;
  }

  function wireCopyButtons() {
    const buttons = Array.from(document.querySelectorAll("[data-copy-target]"));
    buttons.forEach((btn) => {
      const originalLabel = btn.textContent.trim();
      const liveRegionId = btn.getAttribute("data-copy-status");
      const liveRegion = liveRegionId ? document.getElementById(liveRegionId) : null;
      let timer = null;

      btn.addEventListener("click", async () => {
        const targetId = btn.getAttribute("data-copy-target");
        const target = targetId ? document.getElementById(targetId) : null;
        if (!target) return;

        const text = (target.textContent || "").trim();
        let ok = false;
        try {
          ok = await copyText(text);
        } catch {
          ok = false;
        }

        if (timer) window.clearTimeout(timer);
        if (ok) {
          btn.setAttribute("data-copied", "true");
          btn.textContent = btn.getAttribute("data-copied-label") || "Copied";
          if (liveRegion) liveRegion.textContent = "Copied to clipboard.";
        } else {
          const sel = window.getSelection();
          if (sel) {
            const range = document.createRange();
            range.selectNodeContents(target);
            sel.removeAllRanges();
            sel.addRange(range);
          }
          btn.textContent = "Selected — press Ctrl+C";
          if (liveRegion) liveRegion.textContent = "Text selected. Press Ctrl+C or Cmd+C to copy.";
        }

        timer = window.setTimeout(() => {
          btn.removeAttribute("data-copied");
          btn.textContent = originalLabel;
        }, 2200);
      });
    });
  }

  document.querySelectorAll("[data-tablist]").forEach(wireTabGroup);
  wireCopyButtons();
})();
