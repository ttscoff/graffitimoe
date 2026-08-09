(() => {
  const overlay = document.getElementById("mac-app-overlay");
  const openBtns = document.querySelectorAll("[data-mac-overlay-open]");
  if (!overlay || openBtns.length === 0) return;

  const focusableSelector =
    'a[href], button:not([disabled]), [tabindex]:not([tabindex="-1"])';

  let lastOpener = null;

  function openOverlay(opener) {
    lastOpener = opener || null;
    overlay.hidden = false;
    document.documentElement.classList.add("mac-overlay-open");
    const panel = overlay.querySelector(".mac-overlay-panel");
    const focusTarget =
      panel?.querySelector(".mac-overlay-download") ||
      panel?.querySelector(focusableSelector);
    focusTarget?.focus();
  }

  function closeOverlay() {
    overlay.hidden = true;
    document.documentElement.classList.remove("mac-overlay-open");
    lastOpener?.focus();
  }

  openBtns.forEach((btn) => {
    btn.addEventListener("click", () => openOverlay(btn));
  });
  overlay.querySelectorAll("[data-mac-overlay-close]").forEach((el) => {
    el.addEventListener("click", closeOverlay);
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && !overlay.hidden) {
      event.preventDefault();
      closeOverlay();
    }
  });
})();
