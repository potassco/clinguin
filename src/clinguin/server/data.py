import logging
import os
from argparse import ArgumentParser
from dataclasses import dataclass, field, fields
from enum import IntEnum
from types import SimpleNamespace
from typing import Optional

from pydantic import BaseModel

from .ui_files import prepare_ui_file

log = logging.getLogger(__name__)


class ClinguinValueError(Exception):
    """Custom exception for Clinguin value errors."""


@dataclass
class ClinguinMessage:
    """
    Represents a message in the Clinguin UI.
    Messages can then be used in the Clinguin UI to display alerts and notifications.
    They are included in the domain state using predicate `_clinguin_message`.

    Attributes:
        message_id (str): Unique identifier for the message.
        message_type (str): Type of the message (e.g., "success", "error", "info", "warning").
        title (str): Title of the message.
        content (str): Content or body of the message.
    """

    message_id: str
    message_type: str
    title: str
    content: str


class ContextDto(BaseModel):
    key: str
    value: str


class OperationRequest(BaseModel):
    """Request body for the operation endpoint."""

    operation: str
    context: list[ContextDto] = []
    files: dict[str, str] = {}
    client_version: int


@dataclass
class ClinguinFile:
    """
    Represents a file in the Clinguin system.

    Attributes:
        name (str): The name of the file.
        path (Optional[str]): The path to the file on the server.
        content (Optional[str]): The content of the file, if uploaded.
        active (bool): Whether the file is currently active.
        optional (bool): Whether the file is optional.
    """

    name: str
    path: Optional[str] = None
    content: Optional[str] = field(default=None, repr=False)
    active: bool = False
    optional: bool = True

    @property
    def uploaded(self) -> bool:
        """Check if the file is an uploaded file."""
        return self.content is not None


@dataclass
class DynamicRule:
    """
    Represents a rule added from the UI.

    Attributes:
        rule (str): The rule as a string.
        external (Optional[str]): The external atom associated with the rule to disable/enable.
        is_active (bool): Whether the rule is currently active.
        is_incremental (bool): Whether the rule is incrementally in its own program.
    """

    rule: str
    external: str
    is_active: bool = True
    is_incremental: bool = True

    def __post_init__(self):
        if not self.rule.endswith("."):
            raise ValueError("Rule must end with a period.")

    @property
    def is_show_statement_signature(self) -> bool:
        """Check if the rule is a #show statement."""
        return self.rule.strip().startswith("#show") and ":" not in self.rule

    @property
    def is_show_statement_atom(self) -> bool:
        """Check if the rule is a #show statement with an atom."""
        return self.rule.strip().startswith("#show") and ":" in self.rule

    @property
    def prg(self) -> str:
        """Get the program representation of the rule."""
        if self.is_show_statement_signature:
            return self.rule
        if self.is_show_statement_atom:
            rule_str = self.rule[:-1] + f", {self.external}."
        elif self.is_fact:
            rule_str = self.rule[:-1] + f":- {self.external}."
        else:
            rule_str = self.rule[:-1] + f", {self.external}."

        # if self.is_incremental:
        # return "#program " + self.program_name + ".\n" + rule_str + f" #external {self.external}."

        return rule_str + f" #external {self.external}."

    @property
    def program_name(self) -> str:
        """Get the program representation of the rule."""
        return "prg_" + self.external

    @property
    def is_fact(self) -> bool:
        """Check if the rule represents a single atom."""
        return ":-" not in self.rule

    @property
    def is_constraint(self) -> bool:
        """Check if the rule represents a constraint."""
        return self.rule.startswith(":-")

    def __hash__(self) -> int:
        """Hash by fields that remain stable while the rule is stored in a set."""
        return hash((self.rule, self.external))


@dataclass
class BackendArgs:
    """Base arguments for ClingoBackend."""

    VALID_OPT_MODES = {"opt", "enum", "optN", "ignore"}

    domain_files: list[str] = field(default_factory=list)
    optional_files: list[str] = field(default_factory=list)
    ui_files: list[str] = field(default_factory=list)
    const: list[str] = field(default_factory=list)
    clingo_ctl_arg: list[str] = field(default_factory=list)
    default_opt_mode: str = "ignore"
    opt_timeout: Optional[int] = None
    explicit_show: bool = False

    def __post_init__(self):
        """Validates that file paths exist and are actual files."""
        for file_path in self.domain_files + self.optional_files + self.ui_files:
            if not os.path.isfile(file_path):
                raise ValueError(f"Invalid file path: {file_path} does not exist or is not a file.")

        # Validate `default_opt_mode`
        if self.default_opt_mode not in self.VALID_OPT_MODES:
            valid_options = ", ".join(self.VALID_OPT_MODES)
            raise ValueError(
                f"Invalid default_opt_mode: '{self.default_opt_mode}'. " f"Must be one of: {valid_options}"
            )

        for c in self.const:
            values = c.split("=")
            if (len(values) != 2) or (not values[0]) or (not values[1]):
                raise ValueError("Invalid constant format. Expected name=value.")

        self.ui_files = [prepare_ui_file(file) for file in self.ui_files]
        for file in self.ui_files:
            log.info("UI file replaced and saved in %s", file)

    @classmethod
    def from_args(cls, args: SimpleNamespace):
        """Creates BackendArgs from `args`, filtering out extra fields."""
        valid_fields = {f.name for f in fields(cls)}  # Get valid field names
        filtered_args = {k: v for k, v in vars(args).items() if k in valid_fields}  # Keep only valid fields
        return cls(**filtered_args)

    @classmethod
    def register_options(cls, parser: ArgumentParser):
        """Registers CLI options dynamically based on BackendArgs fields."""
        defaults = cls()  # Create a BackendArgs instance to get default values

        parser.add_argument(
            "--domain-files",
            nargs="+",
            help="Files with the domain-specific encodings.",
            default=defaults.domain_files,
            metavar="",
        )
        parser.add_argument(
            "--optional-files",
            nargs="+",
            help="Optional domain files that can be activated and deactivated.",
            default=defaults.optional_files,
            metavar="",
        )
        parser.add_argument(
            "--ui-files", nargs="+", help="Files defining the UI encodings.", default=defaults.ui_files, metavar=""
        )
        parser.add_argument(
            "-c",
            "--const",
            action="append",
            help="Constant passed to Clingo, e.g., <id>=<term>.",
            default=defaults.const,
            metavar="",
        )
        parser.add_argument(
            "--clingo-ctl-arg",
            action="append",
            help="Arguments passed to the Clingo control object.",
            default=defaults.clingo_ctl_arg,
            metavar="",
        )
        parser.add_argument(
            "--default-opt-mode",
            type=str,
            help="Default optimization mode.",
            default=defaults.default_opt_mode,
            metavar="",
        )
        parser.add_argument(
            "--opt-timeout",
            type=int,
            help="Optional timeout for optimization.",
            default=defaults.opt_timeout,
            metavar="",
        )

        parser.add_argument(
            "--explicit-show",
            help="""If set, the UI encoding will only consider atoms that are shown in the domain encoding.
            Otherwise, all atoms are considered. While this option can improve performance,
            the user must make sure any predicate used in the UI is shown in the domain encoding.""",
            action="store_true",
        )


class ExternalType(IntEnum):
    """
    Enum class for external types, mimics what will come with clingo 6
    #TODO update with clingo 6
    """

    False_ = 2
    Free = 0
    Release = 3
    True_ = 1
