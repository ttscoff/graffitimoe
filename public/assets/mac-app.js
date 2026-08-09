(() => {
  const overlay = document.getElementById("mac-app-overlay");
  const openBtn = document.getElementById("mac-app-open");
  if (!overlay || !openBtn) return;

  const focusableSelector =
    'a[href], button:not([disabled]), [tabindex]:not([tabindex="-1"])';

  function openOverlay() {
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
    openBtn.focus();
  }

  openBtn.addEventListener("click", openOverlay);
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
