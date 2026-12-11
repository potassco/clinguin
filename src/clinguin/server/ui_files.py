"""Preparation and change tracking for UI encoding files."""

from __future__ import annotations

import atexit
import hashlib
import logging
import os
import re
import tempfile
import threading
from pathlib import Path

from .file_watcher import FileWatcher

log = logging.getLogger(__name__)

ENCODINGS_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "templates", "encodings")
_INCLUDE_PATTERN = re.compile(r'(?m)^([ \t]*#include[ \t]+)"([^"]+)"')


def _replace_package_includes(content: str) -> str:
    """Replace package include names with their installed encoding paths."""
    return re.sub(
        r'#include\s+"clinguin\.([^"]+)"',
        lambda match: f'#include "{(Path(ENCODINGS_PATH) / match.group(1)).as_posix()}"',
        content,
    )


class _UIFileManager:
    """Write rewritten UI encodings to a private temporary directory and keep them current."""

    def __init__(self):
        self._temp_dir = tempfile.TemporaryDirectory(prefix=".clinguin-")
        self._outputs: dict[Path, Path] = {}
        self._lock = threading.Lock()
        self._watcher = FileWatcher([], self._refresh_changed_files)

    def _write_rewritten_file(self, source: Path, destination: Path) -> None:
        content = source.read_text(encoding="utf-8")
        content = self._replace_local_includes(source, content)
        content = _replace_package_includes(content)
        temporary_path: Path | None = None
        try:
            with tempfile.NamedTemporaryFile(
                "w",
                delete=False,
                encoding="utf-8",
                dir=self._temp_dir.name,
                prefix=".rewrite-",
            ) as temporary_file:
                temporary_path = Path(temporary_file.name)
                temporary_file.write(content)
            if temporary_path is None:
                raise RuntimeError(f"Could not create temporary copy for {source}")
            os.replace(temporary_path, destination)
        finally:
            if temporary_path is not None and temporary_path.exists():
                temporary_path.unlink()

    def _replace_local_includes(self, source: Path, content: str) -> str:
        """Rewrite relative includes to managed copies, processing included files recursively."""

        def replace_include(match: re.Match[str]) -> str:
            include_name = match.group(2)
            if include_name.startswith("clinguin."):
                return match.group(0)

            include_source = Path(include_name)
            if not include_source.is_absolute():
                include_source = source.parent / include_source
            include_destination = self._process_source(include_source.resolve())
            return f'{match.group(1)}"{include_destination.as_posix()}"'

        return _INCLUDE_PATTERN.sub(replace_include, content)

    def _process_source(self, source: Path) -> Path:
        destination = self._outputs.get(source)
        if destination is not None:
            return destination

        destination_name = hashlib.sha256(os.fsencode(source)).hexdigest() + source.suffix
        destination = Path(self._temp_dir.name) / destination_name
        self._outputs[source] = destination
        self._watcher.add_file(source)
        try:
            self._write_rewritten_file(source, destination)
        except Exception:
            self._outputs.pop(source, None)
            raise
        return destination

    def process(self, file: str) -> str:
        source = Path(file).resolve()
        with self._lock:
            destination = self._process_source(source)
            self._watcher.start()
            return str(destination)

    def _refresh_changed_files(self, changed_files: set[Path]) -> None:
        with self._lock:
            for source in changed_files:
                destination = self._outputs.get(source)
                if destination is None:
                    continue
                try:
                    self._write_rewritten_file(source, destination)
                except (OSError, UnicodeError):
                    log.exception("Could not refresh rewritten UI file from %s", source)
                    continue
                log.info("Refreshed rewritten UI file after edit: %s", source)

    def close(self) -> None:
        """Stop watching UI files and remove their temporary copies."""
        self._watcher.close()
        self._temp_dir.cleanup()


_ui_file_manager: _UIFileManager | None = None
_ui_file_manager_lock = threading.Lock()


def prepare_ui_file(file: str) -> str:
    """Return a temporary, rewritten copy of a UI encoding and watch its source file."""
    global _ui_file_manager
    with _ui_file_manager_lock:
        if _ui_file_manager is None:
            _ui_file_manager = _UIFileManager()
            atexit.register(_ui_file_manager.close)
        return _ui_file_manager.process(file)
