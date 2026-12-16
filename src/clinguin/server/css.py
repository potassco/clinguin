"""Generates Tailwind CSS dynamically from the UI encoding files."""

import logging
import os
import subprocess

log = logging.getLogger(__name__)

_THIS_DIR = os.path.dirname(os.path.abspath(__file__))

SVELTE_DIR = os.path.normpath(os.path.join(_THIS_DIR, "..", "client", "svelte"))

APP_CSS_PATH = os.path.join(SVELTE_DIR, "src", "app.css")

STATIC_DIR = os.path.join(SVELTE_DIR, "static")
GENERATED_CSS_PATH = os.path.join(STATIC_DIR, "generated.css")
TEMP_CSS_FILE = os.path.join(STATIC_DIR, "_temp_build.css")


def _create_temp_css_file(ui_files: list[str]) -> str:
    """Wrapper file: imports the real theme, then points Tailwind's
    scanner at each UI encoding file via @source so classes used
    dynamically in `attr/3` facts get included."""
    os.makedirs(STATIC_DIR, exist_ok=True)

    lines = [f'@import "{APP_CSS_PATH}";']
    lines += [f'@source "{os.path.abspath(f)}";' for f in ui_files]

    with open(TEMP_CSS_FILE, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    return TEMP_CSS_FILE


def _remove_temp_css_file(temp_css_file: str) -> None:
    if os.path.exists(temp_css_file):
        os.remove(temp_css_file)


def generate_tailwind_css(ui_files: list[str]) -> None:
    """Compile Tailwind CSS from the current UI encoding files."""
    temp_css_file = _create_temp_css_file(ui_files)
    log.info("Compiling Tailwind CSS")
    try:
        subprocess.run(
            ["tailwindcss", "-i", temp_css_file, "-o", GENERATED_CSS_PATH],
            check=True,
            capture_output=True,
            text=True,
        )
        log.debug("CSS compiled successfully -> %s", GENERATED_CSS_PATH)
    except subprocess.CalledProcessError as e:
        log.error("CSS compilation failed: %s", e)
        if e.stdout:
            log.error("Tailwind stdout:\n%s", e.stdout.rstrip())
        if e.stderr:
            log.error("Tailwind stderr:\n%s", e.stderr.rstrip())
        raise RuntimeError("CSS compilation failed") from e
    finally:
        _remove_temp_css_file(temp_css_file)


def remove_generated_css() -> None:
    """Removes the compiled generated.css from static/ ."""
    if os.path.exists(GENERATED_CSS_PATH):
        os.remove(GENERATED_CSS_PATH)
        log.info("Removed generated CSS -> %s", GENERATED_CSS_PATH)
