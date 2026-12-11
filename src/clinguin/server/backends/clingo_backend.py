# pylint: disable=R0801
# pylint: disable=too-many-lines
"""
Module that contains the ClingoBackend.
"""

import logging
import time
from collections.abc import Sequence
from pathlib import Path
from typing import Any, Dict, List, Optional, Set, Tuple

from clingexplaid.preprocessors import (
    AssumptionPreprocessor,
    FilterSignature,
)
from clingexplaid.unsat import SubsetComputer
from clingexplaid.unsat.sets import Subset
from clingo import Control, Symbol, SymbolType, parse_term
from clingo.script import enable_python

from clinguin.server.data import (
    BackendArgs,
    ClinguinFile,
    ClinguinMessage,
    ClinguinValueError,
    DynamicRule,
    ExternalType,
    OperationRequest,
)
from clinguin.server.domain_state import DomainState
from clinguin.server.ui import UIState
from clinguin.utils.logging import domctl_log, log_time

# from ....utils.transformer import UsesSignatureTransformer

enable_python()
# pylint: disable=attribute-defined-outside-init
log = logging.getLogger(__name__)


def parse_function_term(value: str) -> Symbol:
    try:
        term = parse_term(value)
        if term.type != SymbolType.Function:
            raise ClinguinValueError(f"Expected a symbol of type function, got: {value}")
        return term
    except Exception as e:
        log.error("Failed to parse term input '%s': %s", value, e)
        raise ClinguinValueError(f"Failed to parse '{value}' as ASP term")


class ClingoBackend:
    """
    This backend contains the basic clingo functionality for a backend using clingo.

      Attributes:
        _args (BackendArgs): Arguments for the backend.
        _ds_constructor (DomainState): DomainState constructor to generate the domain state.

        _constants (dict[str, str]): Constants that might be set interactively.
        _last_request_payload (OperationRequest): Stores the info of the request
        _ctl (Optional[clingo.Control]): Clingo control object for solving `domain-ctl`.
        _ui_state (Optional[UIState]): UIState object managing UI construction.
        _atoms (set[str]): Set of dynamically defined atoms.
        _rules (dict[str, DynamicRule]): Set of dynamically defined rules.
        _assumptions (set[tuple[str, bool]]): Set of assumptions (atom, boolean).
        _externals (dict[str, ExternalType]): External atoms (true, false, released, free).
        _handler (Optional[clingo.SolveHandle]): Solve handle for browsing.
        _iterator (Optional[Iterator]): Iterator for browsing solutions.
        _model (Optional[list[clingo.Symbol]]): Stores the current model.
        _unsat_core (Optional[list[int]]): Stores the unsatisfiable core. Its presence indicates an UNSAT result.
        _cost (list): Cost values assigned to the current model by optimization.
        _optimal (bool): Whether the solution is optimal.
        _optimizing (bool): Whether the request asked for optimal models.
        _messages (list[ClinguinMessage]): Messages sent to the UI. Include warning, errors and information. Reset to empty in each call.

        _domain_state_constructors (list[str]): List of domain state constructors (methods to generate the domain state).
    """

    args_class = BackendArgs
    ds_class = DomainState

    # Set on the initialization
    _request_payload: Optional[OperationRequest]
    _ctl: Optional[Any]
    _ui_state: Optional[Any]  # UIState class
    _atoms: Set[str]
    _assumptions: Set[Tuple[str, bool]]
    _externals: Dict[str, ExternalType]
    _constants: Dict[str, str]
    _files: Dict[str, ClinguinFile]
    _handler: Optional[Any]  # clingo.SolveHandle
    _iterator: Optional[Any]
    _model: Optional[List[Any]]  # clingo.Symbol
    _unsat_core: Optional[List[int]]
    _cost: List[Any]
    _optimal: bool
    _optimizing: bool
    _messages: List[ClinguinMessage]
    _rules: Dict[str, DynamicRule]

    # _explanation_signatures: Set[Tuple[str, int]]
    _explanation_mus: Optional[Subset]
    _assumption_transformer: Optional[AssumptionPreprocessor]

    _auxiliary_symbols: Set[str]
    _grounded_programs: Set[Tuple[str, Tuple[Symbol, ...]]]

    _domain_state_constructors: List[str]

    def __init__(self, args: BackendArgs):
        """
        Creates the clingo backend with the given arguments.
        It will setup all attributes by calling :func:`~_restart()`.

        Generally this method should NOT be overwritten by custom backends.
        Instead, custom backends should overwrite specialized methods.

        Arguments:
            args (BackendArgs): The arguments for the backend. When using it in the CLI these are the arguments registered in :func:`~register_options`.

        """
        self._args = args
        self._ds_constructor = self.ds_class(self)

        # Restart the backend to initialize all internal attributes
        self._restart()

    # ---------------------------------------------
    # Properties
    # ---------------------------------------------

    @property
    def _is_browsing(self):
        """
        Property to tell if clinguin is in browsing mode.
        """
        return self._iterator is not None

    @property
    def _constants_argument_list(self) -> List[str]:
        """
        Gets the constants as a list of strings in the format "-c <name>=<value>"
        """
        return [f"-c {k}={v}" for k, v in self._constants.items()]

    @property
    def _ctl_arguments_list(self) -> list[str]:
        """
        Gets the list of arguments used for creating a control object
        """
        return ["0"] + self._constants_argument_list + [f"--{o}" for o in self._args.clingo_ctl_arg]

    @property
    def _assumption_list(self) -> set[tuple[str, bool]]:
        """
        A list of assumptions in the format of form (a, True) or (a, False)
        """
        return self._assumptions

    @property
    def _context(self) -> list[Any]:
        """
        Gets the current context from the request payload.
        The context is used by the frontend to store relevant information about the current state of the operation.
        """
        return self._request_payload.context if self._request_payload else []

    @property
    def _explanation_on(self) -> bool:
        """
        Property to tell if explanations are currently enabled.
        """
        return self._assumption_transformer is not None

    # ---------------------------------------------
    # Request Preparation
    # ---------------------------------------------

    def _prepare_request(self, request_payload: OperationRequest):
        """
        Ran before the execution of a new operation.
        Sets the request payload.

        Arguments:
            request_payload: The request payload object
        """
        self._request_payload = request_payload
        self._messages.clear()

    # ---------------------------------------------
    # Initialization
    # ---------------------------------------------

    def _restart(self):
        """
        Restarts the backend by setting all attributes,
        initializing controls and grounding.
        It is automatically called when the server starts.

        See Also:
            :func:`~_init_command_line`, :func:`~_init_interactive`,
            :func:`~_outdate`, :func:`~_init_ctl`, :func:`~_ground`
        """
        self._init_command_line()
        self._init_interactive()
        self._outdate()
        self._init_ctl()
        self._ground()

    def _init_command_line(self):
        """
        Initializes the attributes based on the provided arguments.
        It is the place to do any post-processing of the arguments.
        This method is called when the server starts or after a restart.

        Sets:
            _constants (dict[str, str]): Dictionary of constants passed via `-c name=value`.

        Example:

            .. code-block:: python

                    def _init_command_line(self):
                        super()._init_command_line()
                        self._my_custom_attr = self._args.my_custom_option


        Raises:
            ValueError: If a constant is provided in an invalid format.
        """
        self._files = {}
        for path in self._args.domain_files:
            self._add_file(ClinguinFile(name=Path(path).name, path=path, active=True, optional=False))
        for path in self._args.optional_files:
            self._add_file(ClinguinFile(name=Path(path).name, path=path))

        self._constants = {}
        if self._args.const is not None:
            for c in self._args.const:
                name, value = c.split("=")
                self._constants[name] = value

    def _init_interactive(self):
        """
        Initializes the attributes that will change during the interaction.
        This method is called when the server starts or after a restart.

        Sets:
            _context (list): A list to store the context set by the general handler of requests.
            _ctl (Optional[clingo.Control]): The domain control set in `_init_ctl`.
            _ui_state (Optional[UIState]): A UIState object used to handle the UI construction,
            _atoms (set[str]): Stores dynamically set atoms.
            _assumptions (set[tuple[str, bool]]): Assumptions made during interaction.
            _rules (dict[str, DynamicRule]): Rules added during the interaction.
            _externals (dict[str, ExternalType]): External atoms.
            _handler (Optional[clingo.SolveHandle]): Solve handle when browsing.
            _iterator (Optional[Iterator]): Iterator for browsing solutions.
            _model (Optional[list[clingo.Symbol]]): Stores the last found model.
            _unsat_core (Optional[list[int]]): Stores the unsatisfiable core.
            _cost (list): Cost values assigned to the current model.
            _optimal (bool): Whether the current solution is optimal.
            _optimizing (bool): Whether the solver is optimizing.
            _messages (list[ClinguinMessage]): Messages to be displayed in the UI.
            _grounded_programs (set[tuple[str, tuple[clingo.Symbol, ...]]]): Programs that have been grounded.
            _auxiliary_symbols (set[str]): Auxiliary symbols generated during the interaction.
        """
        # Context: Set by the general handler of requests
        self._request_payload = None

        # Domain Control: Set in _init_ctl
        self._ctl = None

        # UIState object to handle the UI construction: Set in every time in _update_ui_state
        self._ui_state = None

        # Atoms and assumptions: Set dynamically in operations during the interaction
        self._atoms = set()
        self._assumptions = set()
        self._externals = {}
        self._rules = {}

        # Handler and Iterator: Set while browsing in next_solution operation
        self._handler = None
        self._iterator = None

        # Attributes from the model: Set in on_model
        self._model = None
        self._unsat_core = None
        self._cost = []
        self._optimal = False
        self._optimizing = False

        # Messages to be shown in the UI: Set dynamically in operations during the interaction
        self._messages = []

        # Auxiliary symbols: Set dynamically when generating auxiliary symbols
        self._auxiliary_symbols = set()

        # Explanation
        self._explanation_mus = None
        self._assumption_transformer = None

    def _init_ctl(self):
        """
        Creates the domain control and loads the domain files.

        See Also:
            :func:`~_create_ctl`, :func:`~_load_and_add`
        """
        # List of programs that have been grounded
        self._grounded_programs = set()

        self._create_ctl()
        self._load_and_add()

    def _create_ctl(self) -> None:
        """
        Initializes the control object (domain-control).
        It is used when the server is started or after a restart.

        See Also:
            :func:`~_load_file`
        """
        log.debug(domctl_log(f"domainctl = Control({self._ctl_arguments_list})"))
        self._ctl = Control(self._ctl_arguments_list)

    def _load_and_add(self) -> None:
        """
        Loads domain files and atoms into the control.

        This method iterates over the domain files and atoms specified in the instance and loads them into the control.
        It raises an exception if a domain file does not exist or if there is a syntax error in the logic program file.

        Raises:
            Exception: If a domain file does not exist or if there is a syntax error in the logic program file.

        See Also:
            :func:`~_load_file`
        """
        for f in self._files.values():
            if not f.active:
                continue
            if f.uploaded and f.content:
                log.debug(domctl_log(f'domctl.add("base", [], <content of {f.name}>)'))
                self._add_prg(f.content)
                continue
            try:
                self._load_file(f.path)
            except Exception as e:
                log.critical("Error loading file %s: %s", f.path, e)
                raise

        for atom in self._atoms:
            self._add_prg(str(atom) + ".")

        for rule in self._rules.values():
            self._add_prg(rule.prg)

    def _add_prg(self, prg: str, program_name: str = "base", arguments: list[Symbol] = None):
        """
        Adds a program to the control object.

        Arguments:
            prg (str): The program content.
            program_name (str): The name of the program (default is "base").
            arguments (list[Symbol], optional): The list of arguments for the program.
        """
        log.debug(domctl_log(f'domctl.add("{program_name}", {arguments or []}, {prg})'))
        if self._explanation_on:
            self._assumption_transformer.process(prg)
            return

        self._ctl.add(program_name, arguments or [], prg)

    def _load_file(self, f):
        """
        Loads a file into the control. This method can be overwritten if any pre-processing is needed.

        Arguments:
            f (str): The file path
        """
        log.debug(domctl_log(f"domctl.load({f!s})"))
        if self._explanation_on:
            self._assumption_transformer.process_files([str(f)])
            return

        self._ctl.load(str(f))

    def _outdate(self):
        """
        Outdates all the dynamic values when a change has been made.
        Any current interaction in the models wil be terminated by canceling the search and removing the iterator.
        """
        if self._handler:
            self._handler.cancel()
            self._handler = None
        self._iterator = None
        self._model = None
        self._explanation_mus = None
        self._assumption_transformer = None
        self._ds_constructor.clear_cache()

    # ---------------------------------------------
    # Setters and Getters
    # ---------------------------------------------

    def _get_new_auxiliary_symbol(self) -> Symbol:
        """
        Generates a new auxiliary symbol.

        Returns:
            Symbol: The newly generated auxiliary symbol.
        """
        s = parse_term(f"aux_{len(self._auxiliary_symbols)}")
        self._auxiliary_symbols.add(str(s))
        return s

    def _add_message(self, message: ClinguinMessage) -> None:
        """
        Adds a message to the backend's message list.
        Messages are then available as part of the domain information for UI display.

        Arguments:
            message (ClinguinMessage): The message to be added
        """
        log.info("Adding message: %s", message)
        self._messages.append(message)

    def _add_file(self, file: ClinguinFile) -> None:
        """
        Registers a file. Uploaded files may replace existing files with the same name
        """
        existing_file = self._files.get(file.name)
        if existing_file is not None and not existing_file.uploaded:
            raise ValueError(f"File {file.name} already exists.")
        self._files[file.name] = file

    def _get_file(self, name: str) -> ClinguinFile:
        """
        Returns a registered file or raises a ValueError if the file is not found.
        """
        if name not in self._files:
            raise ValueError(f"File {name} not found.")
        return self._files[name]

    def _store_request_files(self) -> None:
        """
        Registers the files sent with the current request as uploaded files.
        """
        if self._request_payload is None:
            return
        for name, content in self._request_payload.files.items():
            self._add_file(ClinguinFile(name, content=content))

    def _set_constant(self, name: str, value: Any) -> None:
        """
        Sets a constant in the backend and restarts the control.

        Args:
            name (str): name of the constant
            value (Any): value of the constant
        """
        name = name.strip('"')
        self._constants[name] = value
        value = str(value).strip('"')
        self._constants[name] = value
        log.debug("Constant %s updated successfully to %s", name, value)

    def _add_atom(self, predicate_symbol):
        """
        Adds an atom if it hasn't been already added

        Arguments:
            predicate_symbol (clingo.Symbool): The symbol for the atom
        """
        if predicate_symbol not in self._atoms:
            self._atoms.add(predicate_symbol)

    def _load_externals(self):
        """
        Loads the externals into the control.
        This method is called after grounding to ensure that the externals are loaded.
        """
        # TODO possible point of performance improvements.
        for symbol in self._ctl.symbolic_atoms:
            if symbol.is_external:
                symbol_str = str(symbol.symbol)
                log.debug("Setting external symbol found: %s", symbol_str)
                if symbol_str in self._externals:
                    self._set_external(symbol.symbol, self._externals[symbol_str])
                else:
                    # TODO hopefully in clingo 6 we can access the external value on the control
                    self._externals[symbol_str] = ExternalType.Free

    def _set_external(self, symbol: Symbol, external_type: ExternalType):
        """
        Sets the external value of a symbol.

        Args:
            symbol (clingo.Symbol): The clingo symbol to be set
            external_type (ExternalType): The type of the external (True_, False_, Release, Free)
        """
        if not str(symbol) in self._externals:
            log.warning("Symbol %s not found in externals", str(symbol))
        self._externals[str(symbol)] = external_type
        if external_type == ExternalType.Free:
            log.debug(domctl_log(f"assign_external({symbol}, None)"))
            self._ctl.assign_external(symbol, None)
        elif external_type == ExternalType.True_:
            log.debug(domctl_log(f"assign_external({symbol}, True)"))
            self._ctl.assign_external(symbol, True)
        elif external_type == ExternalType.False_:
            log.debug(domctl_log(f"assign_external({symbol}, False)"))
            self._ctl.assign_external(symbol, False)
        elif external_type == ExternalType.Release:
            log.debug(domctl_log(f"release_external({symbol})"))
            self._ctl.release_external(symbol)

    def _add_assumption(self, symbol, value="true"):
        """
        Adds an assumption to the list of assumptions.

        Args:
            symbol (clingo.Symbol): The clingo symbol to be added as a True assumption
            value (str or bool): The value of the assumption, either "true"/"false" or True/False
        """
        bool_val = value if isinstance(value, bool) else value == "true"
        self._assumptions.add((symbol, bool_val))

    def _add_rule(self, rule: str, incremental: bool = True):
        """
        Adds a rule to the control.

        Args:
            rule (str): The rule to be added
            incremental (bool): Whether the rule is incremental or not. Incremental will ground only the new rule.
        """
        if self._is_browsing:
            self._outdate()
        external = self._get_new_auxiliary_symbol()
        dynamic_rule = DynamicRule(rule, str(external), is_incremental=incremental)
        self._rules[rule] = dynamic_rule
        if not incremental:
            self._init_ctl()
            self._ground()
            self._outdate()
            self._activate_rule(dynamic_rule)
            return
        # This might throw redefinition error perhaps we want to handle it differently
        self._add_prg(dynamic_rule.prg, program_name=dynamic_rule.program_name)
        self._ground(program=dynamic_rule.program_name)
        self._activate_rule(dynamic_rule)
        self._outdate()

    def _deactivate_rule(self, dynamic_rule: DynamicRule):
        """
        Deactivates a dynamic rule by setting its auxiliary symbol to False.

        Args:
            dynamic_rule (DynamicRule): The dynamic rule to be deactivated
        """
        if self._is_browsing:
            self._outdate()

        if dynamic_rule.is_show_statement_signature:
            raise ValueError("Cannot deactivate a #show statement signature.")
        external_symbol = parse_term(dynamic_rule.external)
        self._set_external(external_symbol, ExternalType.False_)
        dynamic_rule.is_active = False

    def _activate_rule(self, dynamic_rule: DynamicRule):
        """
        Activates a dynamic rule by setting its auxiliary symbol to True.

        Args:
            dynamic_rule (DynamicRule): The dynamic rule to be activated
        """
        if self._is_browsing:
            self._outdate()
        external_symbol = parse_term(dynamic_rule.external)
        self._set_external(external_symbol, ExternalType.True_)
        dynamic_rule.is_active = True

    def _explain(self, assumption_signatures: Sequence[Tuple[str, int]] = None):
        """
        Provides an explanation for the current state of the program.

        Notice that facts added as rules will NOT be considered as assumptions even if they match the assumption signatures.
        Use the add_atom method to add facts that should be considered as assumptions in the explanation process.

        Arguments:

            assumption_signatures (Sequence[Tuple[str, int]], optional): A sequence of predicate signatures to filter assumptions.
                Each signature is a tuple of predicate name and arity. If None, no filtering is applied and only assumptions added by the user are considered.

        Returns:

            UnsatisfiableSubset: The minimal unsatisfiable subset of assumptions, if any.
        """
        current_control = self._ctl
        current_grounded_programs = self._grounded_programs.copy()
        assumptions = set(self._assumption_list.copy())
        if assumption_signatures is not None:
            log.debug("Filtering assumptions for explanation with signatures: %s", assumption_signatures)
            self._create_ctl()
            self._grounded_programs = set()
            filters = {FilterSignature(s, a) for s, a in assumption_signatures}
            # pylint: disable=attribute-defined-outside-init
            self._assumption_transformer = AssumptionPreprocessor(
                control=self._ctl,
                filters=filters,
            )
            self._load_and_add()
            self._ground()
            assumptions = set(assumptions).union(list(self._assumption_transformer.assumptions))

        sc = SubsetComputer(self._ctl, assumptions)

        def set_explanation_core(core) -> None:
            self._explanation_mus = sc.mus(core)

        result = self._ctl.solve(assumptions=assumptions, on_core=set_explanation_core)
        if not result.unsatisfiable:
            raise RuntimeError("Program should be unsatisfiable for this explanation technique.")

        self._ctl = current_control
        self._grounded_programs = current_grounded_programs
        return self._explanation_mus

    # ---------------------------------------------
    # Solving
    # ---------------------------------------------

    def _ground(self, program="base", arguments=None):
        """
        Grounds the provided program

        Arguments:
            program (str): The name of the program to ground (defaults to "base")
            arguments (list, optional): The list of arguments to ground the program. Defaults to an empty list.
        """
        arguments = arguments or []
        arguments = [arguments] if not isinstance(arguments, list) else arguments
        log.debug(domctl_log(f"domctl.ground([({program}, {arguments})])"))
        arguments_symbols = [parse_term(a) for a in arguments]
        grounded_program = (program, tuple(arguments_symbols))
        if grounded_program in self._grounded_programs:
            raise ValueError(f"Program {program} with arguments {arguments_symbols} has already been grounded.")

        self._ctl.ground([(program, arguments_symbols)])
        self._grounded_programs.add(grounded_program)
        # TODO Maybe there is a better way to do this without iterating all symbols clingo 6 might have one
        self._load_externals()
        for rule in self._rules.values():
            self._add_prg(rule.prg)
            if rule.is_active:
                self._activate_rule(rule)
            else:
                self._deactivate_rule(rule)

    def _prepare(self):
        """
        Does any preparation before a solve call.
        """

    def _on_model(self, model):
        """
        This method is called each time a model is obtained by the domain control.
        It sets the model, and optimization attributes.
        It can be extended to add custom features of the model.

        Arguments:
            model (clingo.Model): The found clingo model
        """
        self._optimizing = len(model.cost) > 0
        if len(model.cost) > 0:
            log.debug("       Cost: %s", model.cost)
        self._optimal = model.optimality_proven
        self._cost = model.cost

    # ---------------------------------------------
    # UI state
    # ---------------------------------------------

    def _update_ui_state(self):
        """
        Updates the UI state by calling all domain state methods
        and creating a new control object (ui_control) using the UI files provided
        """
        start_time = time.time()
        domain_state = self._ds_constructor.get_domain_state()
        log_time("Getting domain state", time.time() - start_time)
        self._ui_state = UIState(self._args.ui_files, domain_state, self._constants_argument_list)
        start_time = time.time()
        self._ui_state.update_ui_state()
        log_time("Updating UI state", time.time() - start_time)
        self._ui_state.replace_images_with_b64()

    ########################################################################################################

    # ---------------------------------------------
    # Public operations
    # ---------------------------------------------

    def get(self):
        """
        Updates the UI and transforms the facts into a JSON.
        This method will be automatically called after executing all the operations.
        """
        self._update_ui_state()

    def update(self):
        """
        Updates the UI by clearing the cache and computing the models again.
        """
        self._ds_constructor.clear_cache()

    def restart(self):
        """
        Restarts the backend. It will initialize all attributes, remove atoms, assumptions and externals,
        restart the control object by initializing all parameters, controls, ending the browsing and grounding.
        """
        self._restart()

    def ground(self, program, arguments=None):
        """
        Grounds the given program. Notice that the base program is grounded when the server starts.
        This operation can be used for grounding encodings with multiple programs in a multi-shot setting.

        Arguments:
            program (str): The name of the program to ground used in the #program directive
            arguments (tuple, optional): The list of arguments to ground the program. Defaults to an empty list.
            These are the arguments of your #program directive. For instance, in #program step(t). the argument is t.
        """
        self._ground(program, arguments)

    def set_constant(self, name: str, value: Any):
        """
        Sets a constant value. Will reinitialize the control, ground and set arguments
        """
        self._set_constant(name, value)
        self._init_interactive()
        self._outdate()
        self._init_ctl()
        self._ground()

    # ------------- Browsing
    def next_solution(self, opt_mode=None, opt_timeout=None):
        """
        Obtains the next solution. If a no browsing has been started yet, then it calls solve,
        otherwise it iterates the models in the last call. To keep the atoms shown in the solution, use :func:`~select`.

        Arguments:
                opt_mode: The clingo optimization mode, bu default is the default_opt_mode in the arguments,
                            to browse only optimal models use 'optN'
                opt_timeout: The timeout in seconds to find an optimal solution. If not provided, the default timeout
                        provided in the command line is used. If no timeout is provided, it will wait until an optimal
                        solution is found. Otherwise, if the timeout is reached, it will return the current solution
                        without proving optimality.
        """
        opt_timeout = int(opt_timeout) if opt_timeout is not None else None
        if opt_mode is None:
            opt_mode = self._args.default_opt_mode

        if self._ctl.configuration.solve.opt_mode != opt_mode:
            log.debug("Ended browsing since opt mode changed")
            self._outdate()
        optimizing = opt_mode in ["optN", "opt"]
        if not self._iterator:
            log.debug(domctl_log(f"domctl.configuration.solve.opt_mode = {opt_mode}"))
            self._ctl.configuration.solve.enum_mode = "auto"
            self._ctl.configuration.solve.opt_mode = opt_mode
            self._ctl.configuration.solve.models = 0

            self._prepare()
            log.debug(domctl_log(f"domctl.solve({[(str(a),b) for a,b in self._assumption_list]}, yield_=True)"))
            self._handler = self._ctl.solve(self._assumption_list, yield_=True)

            self._iterator = iter(self._handler)
        try:
            start = time.time()
            model = next(self._iterator)
            self._ds_constructor.clear_cache(["_ds_model"])
            self._on_model(model)
            self._model = model.symbols(shown=True, atoms=not self._args.explicit_show, theory=True)
            while optimizing and not model.optimality_proven:
                if len(model.cost) == 0:
                    message = ClinguinMessage(
                        message_id="no_optimization",
                        message_type="warning",
                        title="Browsing Warning",
                        content="Optimization requested but no optimization statement provided",
                    )
                    self._add_message(message)

                    break
                timeout = opt_timeout if opt_timeout is not None else self._args.opt_timeout
                if timeout is not None and time.time() - start > timeout:
                    log.warning(
                        "Timeout for finding optimal model was reached. Returning model without proving optimality."
                    )
                    break
                log.debug("Skipping non-optimal model!")
                model = next(self._iterator)
                self._ds_constructor.clear_cache(["_ds_model"])
                self._on_model(model)

            self._model = model.symbols(shown=True, atoms=not self._args.explicit_show, theory=True)
        except StopIteration:
            if optimizing:
                m = "No more optimal solutions"
            else:
                m = "No more solutions"

            log.info(m)
            self._outdate()
            message = ClinguinMessage(
                message_id="no_more_solutions",
                message_type="info",
                title="Browsing Information",
                content=m,
            )
            self._add_message(message)

    def select(self, show_prg: str = ""):
        """
        Select the current solution during browsing.
        All atoms in the solution are added as assumptions in the backend.

        Arguments:

            show_program (str): An optional show program to filter atoms

        """
        if self._model is None:
            message = ClinguinMessage(
                message_id="no_solution",
                message_type="error",
                title="No solution",
                content="There is no solution to be selected.",
            )
            self._add_message(message)
        else:
            # Here we ignore the external symbols, before we didn't ignore the released ones.
            symbols_to_ignore = [s for s in self._externals.keys()]
            symbols_to_ignore += [s for s in self._auxiliary_symbols]
            if show_prg == "":
                model = self._model
            else:
                model = []
                ctl = Control(["--warn=none"])
                try:
                    ctl.add("base", [], show_prg.strip('"'))
                except RuntimeError as exc:
                    raise Exception("Show program can't be parsed. Make sure it is a valid clingo program.") from exc
                prg = "\n".join([f"{s!s}." for s in self._model])
                ctl.add("base", [], prg)
                ctl.ground([("base", [])])

                def add_shown(m):
                    for s in m.symbols(shown=True):
                        model.append(s)

                ctl.solve(on_model=add_shown)
            for s in model:  # pylint: disable=E1133
                if s not in symbols_to_ignore:
                    self._add_assumption(s, "true")
        self._outdate()

    def stop_browsing(self):
        """
        Stops the current browsing.
        """
        self._outdate()

    def download(self, show_prg=None, file_name="clinguin_download.lp"):
        """
        Downloads the current model. It must be selected first via :func:`~select` .

        Arguments:
            show_prg (_type_, optional): Program to filter output using show statements. Defaults to None.
            file_name (str, optional): The name of the file for the download. Defaults to "clinguin_download.lp".
        """
        if self._model is None:
            m = ClinguinMessage(
                message_id="download_error",
                message_type="error",
                title="Download error",
                content="Cannot download when there is no model selected.",
            )
            self._add_message(m)
            return
        show_prg = show_prg or ""
        prg = "\n".join([f"{s}." for s in self._model])
        ctl = Control()
        ctl.add("base", [], prg)
        try:
            ctl.add("base", [], show_prg.replace('"', ""))
        except RuntimeError as exc:
            raise Exception("Show program can't be parsed. Make sure it is a valid clingo program.") from exc
        ctl.ground([("base", [])])
        with ctl.solve(yield_=True) as hnd:
            for m in hnd:
                atoms = [f"{s!s}." for s in m.symbols(shown=True)]

        final_prg = "\n".join(atoms)

        file_name = file_name.strip('"')
        with open(file_name, "w", encoding="UTF-8") as file:
            file.write(final_prg)
        message = ClinguinMessage(
            message_id="download_success",
            message_type="info",
            title="Download successful",
            content=f"Information saved in file {file_name}.",
        )
        self._add_message(message)

    # -------------- Atoms
    def clear_atoms(self):
        """
        Removes all atoms and resets the backend.
        and finally updates the model and returns the updated gui as a Json structure.
        """
        self._outdate()
        self._atoms = set()
        self._init_ctl()
        self._ground()

    def add_atom(self, predicate):
        """
        Adds an atom, restarts the control and grounds

        Arguments:

            predicate (str): The clingo symbol to be added
        """
        predicate_symbol = parse_function_term(predicate)
        if predicate_symbol not in self._atoms:
            self._add_atom(predicate_symbol)
            self._init_ctl()
            self._ground()
            self._outdate()

    def remove_atom(self, predicate):
        """
        Removes an atom (if present), restarts the control and grounds again

        Arguments:

            predicate (str): The clingo symbol to be added
        """
        predicate_symbol = parse_function_term(predicate)
        if predicate_symbol in self._atoms:
            self._atoms.remove(predicate_symbol)
            self._init_ctl()
            self._ground()
            self._outdate()

    # -------------- Files
    def activate_file(self, name):
        """
        Activates an uploaded or configured optional file.
        """
        self._store_request_files()
        file = self._get_file(name)
        if not file.optional:
            raise ValueError(f"File {name} is always active")
        if file.active:
            return
        file.active = True
        try:
            self._init_ctl()
            self._ground()
        except RuntimeError as e:
            file.active = False
            self._init_ctl()
            self._ground()
            self._add_message(
                ClinguinMessage(
                    message_id="file_not_loaded",
                    message_type="error",
                    title="File not loaded",
                    content=f"{name}: {e}",
                )
            )
        self._outdate()

    def deactivate_file(self, name):
        """
        Deactivates an optional file, restarts the control and grounds.

        Arguments:
            name (str): The name of an uploaded file
        """
        file = self._get_file(name)
        if not file.optional:
            raise ValueError(f"File {name} can't be deactivated")
        if file.active:
            file.active = False
            self._init_ctl()
            self._ground()
            self._outdate()

    def upload_files(self):
        """
        Registers the files sent with this request as optional, inactive files.
        """
        self._store_request_files()
        self._outdate()

    def remove_file(self, name):
        """
        Removes an uploaded or configured optional file from this session.
        Arguments:

            name (str): The name of an uploaded file
        """
        file = self._get_file(name)
        if not file.optional:
            raise ValueError(f"Domain files cannot be removed: {name}")
        del self._files[name]
        if not file.active:
            return
        self._init_ctl()
        self._ground()
        self._outdate()

    # --------------- Assumptions
    def clear_assumptions(self):
        """
        Removes all assumptions.
        """
        # pylint: disable=attribute-defined-outside-init
        self._outdate()
        self._assumptions = set()

    def add_assumption(self, atom, value="true"):
        """
        Adds an atom `a` as an assumption.

        If the value is "true", the atom is assumed to be true.
        This assumption can be considered as an integrity constraint:
        ``:- not a.`` forcing the program to entail the given atom.

        If the value is "false", the atom is assumed to be false:
        This assumption can be considered as an integrity constraint:
        ``:- a.`` forcing the program to never entail the given atom.

        Notice that the assumption must be generated by your domain encoding.

        Arguments:

            atom (str): The clingo symbol to be added as a true assumption
            value (str or bool): The value of the assumption, either "true"/"false" or True/False
        """
        atom_symbol = parse_function_term(atom)
        if atom_symbol not in [a[0] for a in self._assumptions]:
            self._add_assumption(atom_symbol, value)
            self._outdate()

    def remove_assumption(self, atom):
        """
        Removes an atom from the assumptions list regardless of its value.
        This will allow the atom to take any value in the solution.

        Arguments:
            atom (str): The clingo symbol to be removed
        """
        atom_symbol = parse_function_term(atom)
        for a, v in self._assumptions:
            if a == atom_symbol:
                self._assumptions.remove((a, v))
                self._outdate()
                return

    def remove_assumption_signature(self, atom):
        """
        Removes from the list of assumptions those matching the given atom.
        Unlike function remove_assumption, this one allows for partial matches using the
        placeholder constant `any`.
        This will allow the atom to take any value in the solution.

        Arguments:

            atom (str): The atom description as a symbol,
                where the reserver word `any` is used to state that anything can
                take part of that position. For instance, `person(anna,any)`,
                will remove all assumptions of atom person, where the first argument is anna.
        """
        atom_symbol = parse_function_term(atom)
        arity = len(atom_symbol.arguments)
        to_remove = []
        for s, v in self._assumptions:
            if s.match(atom_symbol.name, arity):
                for i, a in enumerate(atom_symbol.arguments):
                    if str(a) != "any" and s.arguments[i] != a:
                        break
                else:
                    to_remove.append((s, v))
                    continue
        for a in to_remove:
            self._assumptions.remove(a)
        if len(to_remove) > 0:
            self._outdate()

    # --------------- Externals
    def set_external(self, atom, value):
        """
        Sets the value of an external. Externals must be defined in the domain files using `#external`.
        The truth value of external atoms can then be provided by the user via this function.

        Arguments:

            atom (str): The clingo symbol to be set
            value (str): The value (release, true or false)
        """
        symbol = parse_function_term(atom)
        name = value.strip('"')
        if name == "release":
            external_type = ExternalType.Release
        elif name == "true":
            external_type = ExternalType.True_
        elif name == "false":
            external_type = ExternalType.False_
        elif name == "free":
            external_type = ExternalType.Free
        else:
            raise ValueError(f"Invalid external value {name}. Must be true, false, release or free")
        self._outdate()

        self._set_external(symbol, external_type)

    # --------------- Rules
    def add_rule(self, rule, incremental=True):
        """
        Adds a dynamic rule to the program. If incremental is True, the rule will be added incrementally.

        Arguments:

            rule (str): The rule to be added
            incremental (bool): Whether to add the rule incrementally (default: True)
        """
        self._add_rule(rule, incremental)

    def deactivate_rule(self, rule: str):
        """
        Deactivates a dynamic rule in the program.

        Arguments:

            rule (str): The rule to be deactivated
        """
        if rule not in self._rules:
            raise ValueError(f"Rule {rule} not found in the program.")

        self._deactivate_rule(self._rules[rule])
        self._outdate()

    def activate_rule(self, rule: str):
        """
        Activates a dynamic rule in the program.

        Arguments:

            rule (str): The rule to be activated
        """
        if rule not in self._rules:
            raise ValueError(f"Rule {rule} not found in the program.")

        self._activate_rule(self._rules[rule])
        self._outdate()

    def clear_rules(self):
        """
        Removes all rules and resets the backend.
        and finally updates the model and returns the updated gui as a Json structure.
        """
        self._outdate()
        self._rules = {}
        self._init_ctl()
        self._ground()

    # -------- Explanation
    def explain(self, assumption_signatures: str = None):
        """
        Provides an explanation for the current state of the program.

        Notice that facts added as rules will NOT be considered as assumptions even if they match the assumption signatures.
        Use the add_atom method to add facts that should be considered as assumptions in the explanation process.

        Arguments:

            assumption_signatures (Sequence[Tuple[str, int]], optional): A sequence of predicate signatures to filter assumptions.
                Each signature is a tuple of predicate name and arity. If None, no filtering is applied and only assumptions added by the user are considered.

        Returns:

            UnsatisfiableSubset: The minimal unsatisfiable subset of assumptions, if any.
        """
        if assumption_signatures is None:
            self._explain()
            return
        signatures = parse_function_term(assumption_signatures)
        if signatures.type != SymbolType.Function:
            raise ValueError("Assumption signatures should be a function, like: ((initial,2),(sudoku,3))")
        if signatures.name != "":
            raise ValueError(
                "Assumption signatures should be a function with an empty name like: ((initial,2),(sudoku,3))"
            )
        try:
            parsed_signatures = [(arg.arguments[0].name, arg.arguments[1].number) for arg in signatures.arguments]
            self._explain(parsed_signatures)
        except Exception as e:
            raise ValueError(
                "Invalid assumption signatures format expected a tuple of tuples ((name, arity), ...), where name is a constant and arity an integer "
                + str(assumption_signatures)
            ) from e
