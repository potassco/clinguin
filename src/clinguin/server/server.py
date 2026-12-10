"""Server module for handling HTTP and WebSocket connections, and redirecting operations to the backend."""

import atexit
import logging
import sys
import time
import traceback
import uuid
from collections.abc import Coroutine, Sequence
from pathlib import Path
from types import SimpleNamespace
from typing import Any, Callable, Union

import uvicorn
from clingo import Function, SymbolType, parse_term
from fastapi import (
    FastAPI,
    HTTPException,
    Request,
    Response,
    WebSocket,
    WebSocketDisconnect,
)
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles

from clinguin.server.backends import ClingoBackend
from clinguin.server.data import ClinguinValueError, OperationRequest
from clinguin.server.json_encoder import JsonEncoder

from ..utils.logging import colored, configure_logging, log_time
from .css import STATIC_DIR, generate_tailwind_css, remove_generated_css
from .file_watcher import FileWatcher

log = logging.getLogger(__name__)


class Server:
    """FastAPI server for handling HTTP and WebSocket connections."""

    def __init__(
        self,
        backend_class: ClingoBackend,
        backend_args: SimpleNamespace,
        port: int = 8000,
        host: str = "127.0.0.1",
        multi: bool = False,
        inspect: bool = False,
        log_level: int | None = None,
        include_ds_in_response: bool = False,
    ):
        """Initialize the server with the given port and host.
        Args:
            port (int): The port to run the server on (8000 by default).
            host (str): The host to run the server on (Local host by default, pass 0.0.0.0 to allow external access).
            multi (bool): Uses one backend instance per client if True.
            log_level (int): The log level for the server
        """
        self.backend_class = backend_class
        self.backend_args = backend_args

        generate_tailwind_css(self.backend_args.ui_files)
        atexit.register(remove_generated_css)

        self.port = port
        self.host = host
        self.multi = multi
        self.inspect = inspect
        self.include_ds_in_response = include_ds_in_response
        self.css_version = 1
        self._ui_file_watcher: FileWatcher | None = None
        self.app = FastAPI()
        self.app.add_event_handler("startup", self._start_ui_file_watcher)
        self.app.add_event_handler("shutdown", self._stop_ui_file_watcher)
        self.app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")
        self.app.add_middleware(
            CORSMiddleware,
            allow_origins=["*"],
            allow_methods=["*"],
            allow_headers=["*"],
        )
        self.sessions: dict[str, WebSocket] = {}
        self.backends: dict[str, ClingoBackend] = {}
        self.backend_versions: dict[str, int] = {}
        self.last_responses: dict[str, dict[str, Any]] = {}
        self.backend: ClingoBackend | None = None
        self.version = 1
        self.last_response: dict[str, Any] | None = None

        if log_level is not None:
            configure_logging(
                stream=sys.stderr, level=log_level, use_color=True
            )  # Set up logging globally # nocoverage

        # Add middleware for request logging
        self.app.middleware("http")(self.log_requests)

        self.app.get("/info")(self.get_info)
        self.app.post("/operation")(self.execute_operation)
        self.app.websocket("/ws")(self.websocket_endpoint)

    async def _start_ui_file_watcher(self) -> None:
        """Watch processed UI files and rebuild Tailwind CSS when they change."""
        self._ui_file_watcher = FileWatcher(self.backend_args.ui_files, self._ui_files_changed)
        self._ui_file_watcher.start()

    async def _stop_ui_file_watcher(self) -> None:
        """Stop the UI file watcher during server shutdown."""
        if self._ui_file_watcher is not None:
            self._ui_file_watcher.close()
            self._ui_file_watcher = None

    def _ui_files_changed(self, changed_files: set[Path]) -> None:
        """Rebuild generated CSS after UI edits."""
        log.info("UI files changed")
        try:
            generate_tailwind_css(self.backend_args.ui_files)
        except (OSError, RuntimeError):
            log.exception("Could not regenerate Tailwind CSS after a UI file change")
            return

        self.css_version += 1
        self._invalidate_cached_response()

    def get_backend(self, session_id: str) -> ClingoBackend:
        """Get the backend for the given session ID."""
        if self.multi:
            if session_id not in self.backends:
                self.backends[session_id] = self.backend_class(args=self.backend_args)
                self.backend_versions[session_id] = 1
            return self.backends[session_id]
        if self.backend is None:
            self.backend = self.backend_class(args=self.backend_args)
        return self.backend

    def _remove_session(self, session_id: str) -> None:
        self.sessions.pop(session_id, None)
        if self.multi:
            self.backends.pop(session_id, None)
            self.backend_versions.pop(session_id, None)
            self.last_responses.pop(session_id, None)

    def _get_version(self, session_id: str) -> int:
        if self.multi:
            return self.backend_versions.setdefault(session_id, 1)
        return self.version

    def _advance_version(self, session_id: str) -> int:
        if self.multi:
            self.backend_versions[session_id] = self._get_version(session_id) + 1
            return self.backend_versions[session_id]
        self.version += 1
        return self.version

    def _get_cached_response(self, session_id: str) -> dict[str, Any] | None:
        if self.multi:
            return self.last_responses.get(session_id)
        return self.last_response

    def _cache_response(self, session_id: str, response: dict[str, Any]) -> None:
        if self.multi:
            self.last_responses[session_id] = response
        else:
            self.last_response = response

    def _invalidate_cached_response(self, session_id: str | None = None) -> None:
        if self.multi:
            if session_id is None:
                self.last_responses.clear()
            else:
                self.last_responses.pop(session_id, None)
        else:
            self.last_response = None

    def get_session_from_request(self, fastapi_request: Request) -> str:
        """Get the backend by inspecting the fastapi request."""
        initiator_session_id = fastapi_request.headers.get("session-id")
        if not initiator_session_id:
            log.error("Missing session ID in headers.")
            raise HTTPException(
                status_code=400,
                detail="Missing session ID in headers.",
            )
        return initiator_session_id

    def run(self) -> None:
        """Run the FastAPI server."""
        log.info("🚀 Starting server on %s:%s", self.host, self.port)
        uvicorn.run(self.app, host=self.host, port=self.port, log_level="warning")

    async def log_requests(
        self, request: Request, call_next: Callable[[Request], Coroutine[Any, Any, Response]]
    ) -> Response:
        """Middleware to log details of every request."""
        log.info(colored(f"=>=>=>=>=>=>=> {request.method} {request.url.path}", "green"))
        start_time = time.time()
        response = await call_next(request)
        duration = time.time() - start_time
        log_time("Total request", duration)
        log.info(colored(f"<------------- {response.status_code} (%.2fs) ", "green"), duration)
        return response

    # ---------- HTTP endpoints ----------

    async def get_info(self, request: Request) -> dict[str, Any]:
        """Retrieve server status or session information."""
        session = self.get_session_from_request(request)
        backend = self.get_backend(session)
        response = {
            "status": "running",
            "version": self._get_version(session),
            "css_version": self.css_version,
            "active_sessions": len(self.sessions),
            "features": {
                "inspector": self.inspect,
            },
        }

        try:
            ui_response = self._get_cached_response(session)
            if ui_response is None:
                backend.get()
                ds = None
                if self.include_ds_in_response:
                    ds = backend._ds_constructor.get_domain_state_dict()
                start_time = time.time()
                ui_response = JsonEncoder.encode(backend._ui_state, ds)
                log_time("Encoding JSON", time.time() - start_time)
                self._cache_response(session, ui_response)
            response.update(ui_response)
            # log.debug("Response: %s", response)
        except Exception as e:
            log.error("Raising exception in endpoint")
            log.error(e)
            log.error(traceback.format_exc())
            raise HTTPException(
                status_code=500,
                detail=f"Failed to retrieve info: {e}",
            ) from e
        return JSONResponse(content=response)

    async def execute_operation(self, request_body: OperationRequest, fastapi_request: Request) -> dict[str, Any]:
        """Execute an operation provided by the client."""

        # Get the backend by inspecting the fastapi request.
        session = self.get_session_from_request(fastapi_request)
        if request_body.client_version < self._get_version(session):
            log.warning("Client version is outdated.")
            raise HTTPException(
                status_code=409,
                detail="Outdated version. Please sync with the latest version.",
            )

        backend = self.get_backend(session)

        try:

            log.info(
                colored(
                    f"=>=> REQUEST OPERATION: {request_body.operation} ",
                    "green",
                )
            )
            log.debug(f"=>=> session={session} | version={request_body.client_version}")

            backend._prepare_request(request_body)
            operation_result = self._execute_backend_operation(backend, request_body.operation)
            version = self._advance_version(session)
            self._invalidate_cached_response(session)
            if not self.multi:
                await self.notify_clients(exclude_session_id=session)

            return {"result": operation_result, "version": version}

        except HTTPException:
            log.error("HTTPException occurred in /operation")
            raise
        except ValueError as e:
            raise HTTPException(status_code=400, detail=str(e)) from e
        except ClinguinValueError as e:
            raise HTTPException(status_code=400, detail=str(e)) from e
        except Exception as e:
            log.error("ERROR IN /operation: %s", repr(e))
            log.error("Handling exception in /operation")
            log.error(e)
            log.error(traceback.format_exc())
            raise HTTPException(
                status_code=500,
                detail=f"Failed to execute operation '{request_body.operation}': {e}",
            ) from e

    # ---------- Helper methods ----------

    def _symbol_to_python(self, symbol):
        """Convert a clingo symbol into a Python value."""
        if symbol.type == SymbolType.String:
            return symbol.string
        if symbol.type == SymbolType.Number:
            return symbol.number
        return str(symbol)

    def _execute_backend_operation(self, backend: ClingoBackend, operation: Union[str, Sequence[str]]):
        """
        Parse an operation string and call the corresponding backend method.
        """
        # if isinstance(operation, str):
        # operation = [operation]
        try:
            term = parse_term(operation)
        except Exception as exc:
            msg = f"Could not parse operation '{operation}' into an atom."
            log.error(msg)
            raise exc
        if term.type != SymbolType.Function:
            raise Exception(f"Operation {term} should be a function but it is {term.type}")

        if term.name == "":
            log.debug("Multiple operation detected")
            operations = term.arguments
        else:
            operations = [term]

        for o in operations:
            print("Context before resolving:", backend._context)
            term = self._resolve_context_value(o, backend._context)
            method_name = term.name
            args = [self._symbol_to_python(arg) for arg in term.arguments]
            log.info(
                colored(
                    f"=> Running backed method: {method_name}({', '.join(map(str, args))})",
                    "green",
                )
            )
            method = getattr(backend, method_name, None)
            if method is None or not callable(method):
                log.error(f"Unknown operation: {method_name}")
                raise HTTPException(
                    status_code=400,
                    detail=f"Unknown operation: {method_name}",
                )
            start_time = time.time()
            method(*args)
            log_time(f"Execution of {method_name}", time.time() - start_time)

    def _resolve_context_value(self, symbol, context):
        print("Resolving context value for symbol:", symbol)
        if symbol.type != SymbolType.Function:
            return symbol
        args = [self._resolve_context_value(a, context) for a in symbol.arguments]
        if symbol.name != "_context_value" or len(args) not in (1, 2):
            return Function(symbol.name, args, symbol.positive)

        key = args[0].string if args[0].type == SymbolType.String else str(args[0])
        context_value = {c.key: c.value for c in context}.get(key)

        if context_value is None or context_value == "":
            default = args[1] if len(args) == 2 else None
            if default is not None:
                return default
            log.error("Missing required value for: %s", key)
            raise HTTPException(status_code=400, detail=f"Missing required value for {key}")

        try:
            log.debug(f"Replaced context key: {key} by: {context_value}")
            return parse_term(context_value)
        except RuntimeError as error:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid value for {key}",
            ) from error

    # ---------- WebSocket endpoint ----------

    async def websocket_endpoint(self, websocket: WebSocket) -> None:
        """Handle WebSocket connections for session management."""
        await websocket.accept()
        session_id = str(uuid.uuid4())
        self.sessions[session_id] = websocket
        log.info(colored("=>=>=>=>=>=>=> WS", "blue"))
        log.info("WebSocket connected: %s", session_id)
        try:
            await websocket.send_json({"message": "Connected", "session_id": session_id})
            while True:
                await websocket.receive_json()
                # Handle incoming WebSocket messages (e.g., operations, pings)
                # if "operation" in data:
                #     await websocket.send_json({"message": f"Operation {data['operation']} received"})
        except WebSocketDisconnect:
            log.info(colored("<-------------", "blue"))
            log.info("Client %s disconnected", session_id)
            self._remove_session(session_id)
        except (ValueError, TypeError, RuntimeError) as e:  # nocoverage
            log.error("Error: %s", e)
            await websocket.send_json({"error": str(e)})
            self._remove_session(session_id)

    async def notify_clients(self, exclude_session_id: str | None = None) -> None:
        """Notify all connected clients of a version update in single-backend mode."""
        log.info("Notifying clients of version update")
        disconnected_sessions: list[str] = []

        for session_id, websocket in self.sessions.items():
            if session_id == exclude_session_id:
                continue
            try:
                await websocket.send_json({"type": "version_update", "new_version": self.version})
            except WebSocketDisconnect:  # nocoverage
                log.info(colored("<-------------", "blue"))
                log.info("Client %s disconnected", session_id)
                disconnected_sessions.append(session_id)

        # Remove disconnected sessions
        for session_id in disconnected_sessions:
            del self.sessions[session_id]  # nocoverage
