"""Polling file watcher used by the server's UI file helpers."""

from __future__ import annotations

import logging
import threading
from collections.abc import Callable, Iterable
from pathlib import Path
from typing import Optional

log = logging.getLogger(__name__)

FileSignature = tuple[int, int, int]


class FileWatcher:
    """Call a callback when one or more watched files are edited."""

    def __init__(
        self,
        files: Iterable[str],
        on_change: Callable[[set[Path]], None],
        poll_interval: float = 0.25,
    ):
        self._on_change = on_change
        self._poll_interval = poll_interval
        self._files: dict[Path, Optional[FileSignature]] = {Path(file).resolve(): None for file in files}
        self._lock = threading.Lock()
        self._stop = threading.Event()
        self._thread: Optional[threading.Thread] = None

    @staticmethod
    def _signature(file: Path) -> FileSignature:
        stat = file.stat()
        return stat.st_mtime_ns, stat.st_size, stat.st_ino

    def start(self) -> None:
        """Start monitoring files, if any were registered."""
        with self._lock:
            if self._thread is not None or not self._files:
                return

            for file in self._files:
                try:
                    self._files[file] = self._signature(file)
                except FileNotFoundError:
                    self._files[file] = None

            self._stop.clear()
            self._thread = threading.Thread(target=self._watch, name="clinguin-file-watcher", daemon=True)
            self._thread.start()

    def add_file(self, file: str | Path) -> None:
        """Add a file to the watch list, including while the watcher is running."""
        path = Path(file).resolve()
        with self._lock:
            if path in self._files:
                return
            try:
                signature = self._signature(path)
            except FileNotFoundError:
                signature = None
            self._files[path] = signature

    def _watch(self) -> None:
        while not self._stop.wait(self._poll_interval):
            changed: set[Path] = set()
            updated_signatures: dict[Path, Optional[FileSignature]] = {}

            with self._lock:
                files = list(self._files.items())
            previous_signatures = dict(files)

            for file, previous_signature in files:
                try:
                    signature = self._signature(file)
                except FileNotFoundError:
                    signature = None
                except OSError:
                    log.exception("Could not inspect watched file %s", file)
                    continue

                if signature == previous_signature:
                    continue

                updated_signatures[file] = signature
                if signature is not None:
                    changed.add(file)

            if changed:
                self._on_change(changed)

            with self._lock:
                for file, signature in updated_signatures.items():
                    if self._files.get(file) == previous_signatures[file]:
                        self._files[file] = signature

    def close(self) -> None:
        """Stop the background watcher."""
        self._stop.set()
        thread = self._thread
        if thread is not None:
            thread.join()
            self._thread = None
