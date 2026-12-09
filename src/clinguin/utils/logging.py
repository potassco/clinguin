"""
Setup project wide loggers.

This is a thin wrapper around Python's logging module. It supports colored
logging.
"""

import logging
from typing import Any, TextIO

NOTSET = logging.NOTSET
DEBUG = logging.DEBUG
INFO = logging.INFO
WARNING = logging.WARNING
ERROR = logging.ERROR
CRITICAL = logging.CRITICAL

COLORS = {
    "GREY": "\033[90m",
    "BLUE": "\033[94m",
    "MAGENTA": "\33[95m",
    "CYAN": "\33[96m",
    "GREEN": "\033[92m",
    "YELLOW": "\033[93m",
    "RED": "\033[91m",
    "NORMAL": "\033[0m",
}

log = logging.getLogger(__name__)


class SingleLevelFilter(logging.Filter):
    """
    Filter levels.
    """

    passlevel: int
    reject: bool

    def __init__(self, passlevel: int, reject: bool):
        # pylint: disable=super-init-not-called
        self.passlevel = passlevel
        self.reject = reject

    def filter(self, record: logging.LogRecord) -> bool:
        if self.reject:
            return record.levelno != self.passlevel  # nocoverage

        return record.levelno == self.passlevel


def configure_logging(stream: TextIO, level: int, use_color: bool) -> None:
    """
    Configure application logging.
    """

    def format_str(color: str) -> str:
        if use_color:
            return f"{COLORS[color]}%(levelname).4s:{COLORS['GREY']} %(module)-10.10s  - %(message)s{COLORS['NORMAL']}"
        return "%(levelname).4s:  - %(message)s"  # nocoverage

    def make_handler(level: int, color: str) -> "logging.StreamHandler[TextIO]":
        handler = logging.StreamHandler(stream)
        handler.addFilter(SingleLevelFilter(level, False))
        handler.setLevel(level)
        formatter = logging.Formatter(format_str(color))
        handler.setFormatter(formatter)
        return handler

    handlers = [
        make_handler(logging.INFO, "GREEN"),
        make_handler(logging.WARNING, "YELLOW"),
        make_handler(logging.DEBUG, "BLUE"),
        make_handler(logging.ERROR, "RED"),
    ]
    logging.basicConfig(handlers=handlers, level=level)
    for logger_name in ("httpx", "httpcore", "websockets"):
        logging.getLogger(logger_name).setLevel(logging.WARNING)


def get_logger(name: str) -> logging.Logger:
    """
    Get a logger with the given name.
    """
    return logging.getLogger(name)


def colored(s: str, color: str) -> str:
    """
    Returns the string colored by the given color.

    Args:
        color (str): A color name: GREY, BLUE, GREEN, YELLOW, RED
    """
    return f"{COLORS[color.upper()]}{s}{COLORS['NORMAL']}"


def uictl_log(text: Any) -> str:
    """
    Adds the color of the ui control to the given text for logging

    Args:
        text (Any): The text to log

    Returns:
        str: The colored text
    """
    return colored(text, "CYAN")


def domctl_log(text: Any) -> str:
    """
    Adds the color of the domain control to the given text for logging

    Args:
        text (Any): The text to log

    Returns:
        str: The colored text
    """
    return colored(text, "MAGENTA")


def log_time(process, time):
    """
    Logs the time taken for a given process.

    Args:
        process (str): The name of the process.
        time (float): The time taken in seconds.
    """
    log.debug("%s ↠ %s: %s", colored("⏲", "YELLOW"), process, colored(f"{time:.2f}", "YELLOW"))
