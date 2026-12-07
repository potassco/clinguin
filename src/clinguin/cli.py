"""
CLI module to start client and server from the command line.
"""

import sys
import threading
from pathlib import Path

from clinguin.client.client import Client
from clinguin.server.server import Server

from .templates import create_quick_start
from .utils.logging import configure_logging
from .utils.parser import get_parser


def main() -> None:
    """
    Run the main function.
    """
    parser = get_parser()
    args = parser.parse_args()

    if args.command == "init":
        destination = Path(args.directory)

        try:
            create_quick_start(destination, args.force)
        except FileExistsError as error:
            parser.error(f"Files already exist: {error}")

        print(f"Created quick-start UI in {destination.resolve()}")
        return

    configure_logging(sys.stderr, args.log, sys.stderr.isatty())
    if args.command == "server":
        args_cls = args.backend_class.args_class
        server = Server(
            backend_class=args.backend_class,
            backend_args=args_cls.from_args(args),
            port=args.server_port,
            host=args.server_host,
            multi=args.multi,
            dev=args.dev,
            inspect=args.inspect,
            include_ds_in_response=args.include_ds_in_response,
        )
        server.run()
    elif args.command == "client":
        client = Client(
            port=args.client_port,
            host=args.client_host,
            server_url=args.server_url,
            build=args.build,
            theme=args.theme,
            assets=args.assets,
            open=args.open,
        )
        client.run()
    elif args.command == "share":
        args_cls = args.backend_class.args_class
        server = Server(
            backend_class=args.backend_class,
            backend_args=args_cls.from_args(args),
            port=args.server_port,
            host=args.server_host,
            multi=args.multi,
            dev=args.dev,
            inspect=args.inspect,
            include_ds_in_response=args.include_ds_in_response,
        )
        client = Client(
            port=args.client_port,
            host=args.client_host,
            server_url=f"http://{args.server_host}:{args.server_port}",
            build=args.build,
            theme=args.theme,
            assets=args.assets,
            open=args.open,
        )

        server_thread = threading.Thread(target=server.run, name="clinguin-server", daemon=True)
        server_thread.start()

        print("-----------------------------------------------")
        print(f"Running URL: http://localhost:{args.client_port}")
        print(f"To expose it with ngrok: ngrok http {args.client_port}")
        print("-----------------------------------------------")
        client.run()
