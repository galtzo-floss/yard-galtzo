import "./styles.css";
import { mount } from "svelte";
import { FlappyBoard } from "flappy-board";
import type { BoardRow } from "flappy-board";

type ThemeMode = "system" | "light" | "dark";

const THEME_STORAGE_KEY = "theme";

function readStoredTheme(): ThemeMode {
  try {
    const raw = window.localStorage.getItem(THEME_STORAGE_KEY);
    if (raw === "light" || raw === "dark") return raw;
  } catch {
    // Ignore storage access errors (e.g. private browsing / restricted origins)
  }
  return "system";
}

function applyThemeToDocument(doc: Document | null, mode: ThemeMode): void {
  if (!doc || !doc.documentElement) return;
  if (mode === "light" || mode === "dark") {
    doc.documentElement.setAttribute("data-theme", mode);
  } else {
    doc.documentElement.removeAttribute("data-theme");
  }
}

function syncNavIframeTheme(mode: ThemeMode): void {
  const navFrame = document.getElementById("nav") as HTMLIFrameElement | null;
  if (!navFrame) return;
  try {
    applyThemeToDocument(navFrame.contentDocument, mode);
  } catch {
    // Cross-origin iframe; ignore
  }
}

function updateThemeControls(mode: ThemeMode): void {
  const buttons = document.querySelectorAll<HTMLButtonElement>(
    "[data-galtzo-theme-choice]"
  );
  buttons.forEach((btn) => {
    const choice = btn.dataset.galtzoThemeChoice;
    const active = choice === mode;
    btn.setAttribute("aria-pressed", active ? "true" : "false");
    btn.classList.toggle("is-active", active);
  });
}

function setThemeMode(mode: ThemeMode): void {
  try {
    if (mode === "light" || mode === "dark") {
      window.localStorage.setItem(THEME_STORAGE_KEY, mode);
    } else {
      window.localStorage.removeItem(THEME_STORAGE_KEY);
    }
  } catch {
    // Ignore storage access errors
  }
  applyThemeToDocument(document, mode);
  syncNavIframeTheme(mode);
  updateThemeControls(mode);
}

function initThemeController(): void {
  const initialMode = readStoredTheme();
  applyThemeToDocument(document, initialMode);
  syncNavIframeTheme(initialMode);
  updateThemeControls(initialMode);

  const buttons = document.querySelectorAll<HTMLButtonElement>(
    "[data-galtzo-theme-choice]"
  );
  buttons.forEach((btn) => {
    btn.addEventListener("click", () => {
      const choice = btn.dataset.galtzoThemeChoice;
      if (choice === "system" || choice === "light" || choice === "dark") {
        setThemeMode(choice);
      }
    });
  });

  const navFrame = document.getElementById("nav") as HTMLIFrameElement | null;
  if (navFrame) {
    navFrame.addEventListener("load", () => {
      syncNavIframeTheme(readStoredTheme());
    });
  }

  window.addEventListener("storage", (event) => {
    if (event.key === THEME_STORAGE_KEY || event.key === null) {
      const next = readStoredTheme();
      applyThemeToDocument(document, next);
      syncNavIframeTheme(next);
      updateThemeControls(next);
    }
  });

  if (typeof window.matchMedia === "function") {
    const mq = window.matchMedia("(prefers-color-scheme: dark)");
    const onMediaChange = () => {
      if (readStoredTheme() === "system") {
        applyThemeToDocument(document, "system");
        syncNavIframeTheme("system");
      }
    };
    if (typeof mq.addEventListener === "function") {
      mq.addEventListener("change", onMediaChange);
    }
  }
}

interface BoardPayload {
  label?: string;
  interval?: number;
  rows?: BoardRow[];
}

function initFlappyBoard(): void {
  const container = document.getElementById("yard-galtzo-board");
  const dataNode = document.getElementById("yard-galtzo-board-data");
  if (!container || !dataNode || !dataNode.textContent) return;

  let payload: BoardPayload;
  try {
    payload = JSON.parse(dataNode.textContent) as BoardPayload;
  } catch {
    return;
  }

  const rows = Array.isArray(payload.rows) ? payload.rows : [];
  if (rows.length === 0) return;

  const prefersReducedMotion =
    typeof window.matchMedia === "function" &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  container.textContent = "";

  mount(FlappyBoard, {
    target: container,
    props: {
      rows,
      variant: "compact",
      controls: false,
      interval: typeof payload.interval === "number" ? payload.interval : 5000,
      paused: prefersReducedMotion,
      label: payload.label || "Gem statistics",
      class: "flappy-theme-neon yard-galtzo-flappy",
    },
  });
}

// Narrow screens collapse the nav and theme switch behind a menu button.
// CSS only collapses once this has run, so the menu stays usable without JS.
function initMenu(): void {
  const header = document.querySelector<HTMLElement>(".yard-galtzo-header");
  const toggle = header?.querySelector<HTMLButtonElement>(".yard-galtzo-menu-toggle");
  const menu = header?.querySelector<HTMLElement>(".yard-galtzo-menu");
  if (!header || !toggle || !menu) return;

  const setOpen = (open: boolean) => {
    header.classList.toggle("is-menu-open", open);
    toggle.setAttribute("aria-expanded", open ? "true" : "false");
    toggle.setAttribute("aria-label", open ? "Close menu" : "Menu");
  };

  toggle.addEventListener("click", () => {
    setOpen(toggle.getAttribute("aria-expanded") !== "true");
  });
  header.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && header.classList.contains("is-menu-open")) {
      setOpen(false);
      toggle.focus();
    }
  });
  menu.addEventListener("click", (event) => {
    if ((event.target as Element | null)?.closest("a")) setOpen(false);
  });
  document.addEventListener("click", (event) => {
    if (!header.contains(event.target as Node)) setOpen(false);
  });
  header.classList.add("has-menu-toggle");
}

function boot(): void {
  initMenu();
  initThemeController();
  initFlappyBoard();
}

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", boot);
} else {
  boot();
}
