"""Bundled Clinguin project templates."""

from importlib import resources
from pathlib import Path

TEMPLATE_FILES = "ui.lp"


def create_quick_start(destination: Path, force: bool = False) -> None:
    """Copy the quick-start file into a directory."""
    targets = [destination / TEMPLATE_FILES]

    if not force:
        existing = [path.name for path in targets if path.exists()]
        if existing:
            raise FileExistsError(", ".join(existing))

    destination.mkdir(parents=True, exist_ok=True)
    source = resources.files("clinguin.templates").joinpath("quick_start")

    for target in targets:
        target.write_bytes(source.joinpath(TEMPLATE_FILES).read_bytes())
