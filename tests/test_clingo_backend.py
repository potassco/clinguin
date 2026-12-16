"""
Test cases for main application functionality using pytest.
"""

import os
import time
from pathlib import Path

import pytest
from clingo import parse_term

from clinguin.server.backends import BackendArgs, ClingoBackend
from clinguin.server.data import (
    ClinguinFile,
    ClinguinMessage,
    ClinguinValueError,
    DynamicRule,
    ExternalType,
    OperationRequest,
)
from clinguin.server.ui_files import ENCODINGS_PATH, prepare_ui_file


def test_args_invalid_path():
    with pytest.raises(ValueError):
        BackendArgs(domain_files=["wrong/encoding.lp"])


def test_package_includes_are_rewritten(tmp_path):
    ui_file = tmp_path / "ui.lp"
    ui_file.write_text('#include "clinguin.ui.lp".\n', encoding="utf-8")

    processed_file = prepare_ui_file(str(ui_file))
    with open(processed_file, "r", encoding="utf-8") as file:
        contents = file.read()

    expected_include = (Path(ENCODINGS_PATH) / "ui.lp").as_posix()
    assert f'#include "{expected_include}".' in contents


def test_package_include_copy_refreshes_when_source_changes(tmp_path):
    ui_file = tmp_path / "ui.lp"
    ui_file.write_text('#include "clinguin.ui.lp".\n', encoding="utf-8")

    processed_file = Path(prepare_ui_file(str(ui_file)))
    ui_file.write_text('#include "clinguin.menu.lp".\n', encoding="utf-8")

    deadline = time.monotonic() + 3
    while time.monotonic() < deadline:
        contents = processed_file.read_text(encoding="utf-8")
        if "menu.lp" in contents:
            break
        time.sleep(0.05)

    expected_include = (Path(ENCODINGS_PATH) / "menu.lp").as_posix()
    assert f'#include "{expected_include}".' in contents


def test_relative_includes_are_rewritten_recursively_and_watched(tmp_path):
    ui_file = tmp_path / "ui.lp"
    first_include = tmp_path / "parts" / "first.lp"
    second_include = first_include.parent / "nested" / "second.lp"
    second_include.parent.mkdir(parents=True)

    ui_file.write_text('#include "parts/first.lp".\n', encoding="utf-8")
    first_include.write_text('#include "nested/second.lp".\nfirst_fact.\n', encoding="utf-8")
    second_include.write_text("before_edit.\n", encoding="utf-8")

    processed_ui_file = Path(prepare_ui_file(str(ui_file)))
    processed_first_include = Path(processed_ui_file.read_text(encoding="utf-8").split('"')[1])
    processed_second_include = Path(processed_first_include.read_text(encoding="utf-8").split('"')[1])

    assert processed_first_include != first_include
    assert processed_second_include != second_include
    assert "first_fact." in processed_first_include.read_text(encoding="utf-8")
    assert "before_edit." in processed_second_include.read_text(encoding="utf-8")

    second_include.write_text("after_edit.\n", encoding="utf-8")
    deadline = time.monotonic() + 3
    while time.monotonic() < deadline:
        contents = processed_second_include.read_text(encoding="utf-8")
        if "after_edit." in contents:
            break
        time.sleep(0.05)

    assert "after_edit." in contents


def test_args_invalid_opt_mode():
    with pytest.raises(ValueError):
        BackendArgs(domain_files=["tests/data/encoding.lp"], default_opt_mode="invalid_mode")


def test_args_invalid_const_format():
    with pytest.raises(ValueError):
        BackendArgs(domain_files=["tests/data/encoding.lp"], const=["c,1"])


def test_args_invalid_optional_path():
    with pytest.raises(ValueError):
        BackendArgs(optional_files=["wrong/optional.lp"])


def test_optional_files_initialized(tmp_path):
    optional_file = tmp_path / "optional.lp"
    optional_file.write_text("optional_fact.", encoding="utf-8")

    backend = ClingoBackend(BackendArgs(optional_files=[str(optional_file)]))

    assert backend._files["optional.lp"] == ClinguinFile("optional.lp", path=str(optional_file))


def test_optional_files_in_domain_state(tmp_path):
    optional_file = tmp_path / "optional.lp"
    optional_file.write_text("optional_fact.", encoding="utf-8")

    backend = ClingoBackend(BackendArgs(optional_files=[str(optional_file)]))

    files_state = backend._ds_constructor._ds_files

    assert '_clinguin_file("optional.lp",optional).' in files_state
    assert '_clinguin_file_content("optional.lp"' not in files_state
    assert '_clinguin_file("optional.lp",active).' not in files_state


def test_domain_files_initialized():
    backend = ClingoBackend(BackendArgs(domain_files=["tests/data/encoding.lp"]))
    files_state = backend._ds_constructor._ds_files

    assert backend._files["encoding.lp"] == ClinguinFile(
        "encoding.lp", path="tests/data/encoding.lp", active=True, optional=False
    )
    assert '_clinguin_file("encoding.lp").' in files_state
    assert '_clinguin_file("encoding.lp",active).' in files_state
    assert '_clinguin_file("encoding.lp",optional).' not in files_state


def test_domain_files_cannot_be_changed():
    backend = ClingoBackend(BackendArgs(domain_files=["tests/data/encoding.lp"]))
    for operation in (backend.activate_file, backend.deactivate_file, backend.remove_file):
        with pytest.raises(ValueError):
            operation("encoding.lp")


def test_activate_deactivate_optional_file():
    backend = ClingoBackend(BackendArgs(optional_files=["tests/data/file_handling/optional-one.lp"]))

    backend.activate_file("optional-one.lp")
    assert backend._files["optional-one.lp"].active
    assert '_clinguin_file("optional-one.lp",active).' in backend._ds_constructor._ds_files

    backend.deactivate_file("optional-one.lp")
    assert not backend._files["optional-one.lp"].active


def test_activate_invalid_file():
    backend = ClingoBackend(BackendArgs(optional_files=["tests/data/file_handling/upload-invalid.lp"]))

    backend.activate_file("upload-invalid.lp")

    assert not backend._files["upload-invalid.lp"].active
    assert [m.message_id for m in backend._messages] == ["file_not_loaded"]


def test_upload_and_activate_from_request():
    backend = ClingoBackend(BackendArgs(domain_files=["tests/data/encoding.lp"]))

    backend._prepare_request(OperationRequest(operation="upload_files", client_version=0, files={"up.lp": "up."}))
    backend.upload_files()
    assert backend._files["up.lp"].uploaded
    assert not backend._files["up.lp"].active

    backend._prepare_request(OperationRequest(operation="activate_file", client_version=0, files={"new.lp": "new."}))
    backend.activate_file("new.lp")
    assert backend._files["new.lp"].active


def test_args_defaults():
    args = BackendArgs(domain_files=["tests/data/encoding.lp"])
    assert args.domain_files == ["tests/data/encoding.lp"]
    assert args.optional_files == []
    assert args.ui_files == []
    assert args.const == []
    assert args.clingo_ctl_arg == []
    assert args.default_opt_mode == "ignore"
    assert args.opt_timeout is None


def test_init():
    """Test initialization of the logging module."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"], const=["myconst=1"])
    backend = ClingoBackend(args)
    assert backend._ds_constructor.__class__.__name__ == "DomainState"
    assert backend._constants == {"myconst": "1"}
    assert backend._context == []
    assert backend._ctl.__class__.__name__ == "Control"
    assert backend._ui_state is None
    assert backend._atoms == set()
    assert backend._assumptions == set()
    assert backend._externals == {"on": ExternalType.Free}
    assert backend._handler is None
    assert backend._iterator is None
    assert backend._model is None
    assert backend._unsat_core is None
    assert backend._cost == []
    assert not backend._optimal
    assert not backend._optimizing
    assert backend._messages == []


def test_grounding_same_program_twice_raises_value_error():
    backend = ClingoBackend(BackendArgs(domain_files=["tests/data/encoding.lp"]))

    with pytest.raises(ValueError, match="already been grounded"):
        backend._ground()


def test_interaction_browse_select_download():
    """Test initialization of the logging module."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)
    backend.get()
    assert backend._model is not None
    assert len(backend._model) == 3
    assert backend._unsat_core is None
    assert backend._handler is None
    assert backend._iterator is None
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_browsing" not in ds["_ds_browsing"]

    backend.next_solution()
    assert backend._model is not None
    assert backend._handler is not None
    assert backend._iterator is not None
    assert len(backend._assumptions) == 0
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_browsing" in ds["_ds_browsing"]

    backend.download()
    assert backend._messages[0] == ClinguinMessage(
        "download_success", "info", "Download successful", "Information saved in file clinguin_download.lp."
    )
    assert os.path.isfile("clinguin_download.lp")

    backend.download("", "my_file.lp")
    assert backend._messages[0] == ClinguinMessage(
        "download_success", "info", "Download successful", "Information saved in file clinguin_download.lp."
    )
    assert os.path.isfile("my_file.lp")

    os.remove("clinguin_download.lp")
    os.remove("my_file.lp")

    backend.select()
    assert len(backend._assumptions) == 3
    assert backend._handler is None
    assert backend._iterator is None

    with pytest.raises(ClinguinValueError):
        backend.download()


def test_interaction_assumptions():
    """Test initialization of the logging module."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)
    symbolc = parse_term("object(c)")

    backend.add_assumption("object(c)", "true")
    assert (symbolc, True) in backend._assumptions
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_all(object(c))" in ds["_ds_cautious"]
    assert "_all(object(d))" not in ds["_ds_cautious"]
    assert "_clinguin_assume(object(c),true)" in ds["_ds_assume"]

    backend.add_assumption("wrong", "true")  # An invalid assumption
    symbolw = parse_term("wrong")
    assert (symbolw, True) in backend._assumptions
    assert (symbolc, True) in backend._assumptions
    ds = backend._ds_constructor.get_domain_state_dict()
    assert ds["_ds_unsat"] == ["_clinguin_unsat"]
    assert "_clinguin_assume(wrong,true)" in ds["_ds_assume"]
    assert "_clinguin_assume(object(c),true)" in ds["_ds_assume"]

    backend.remove_assumption_signature("object(any)")
    assert (symbolw, True) in backend._assumptions
    assert (symbolc, True) not in backend._assumptions

    backend.clear_assumptions()
    assert (symbolw, True) not in backend._assumptions
    ds = backend._ds_constructor.get_domain_state_dict()
    assert ds["_ds_unsat"] == []

    backend.add_assumption("object(c)", "false")
    assert (symbolc, False) in backend._assumptions
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_all(object(c))" not in ds["_ds_brave"]
    assert "_clinguin_assume(object(c),false)" in ds["_ds_assume"]

    backend.remove_assumption("object(c)")
    assert (symbolc, False) not in backend._assumptions

    backend.add_assumption("object(c)", True)
    assert (symbolc, True) in backend._assumptions
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_assume(object(c),true)" in ds["_ds_assume"]

    backend.clear_assumptions()
    backend.add_assumption("object(c)", False)
    assert (symbolc, False) in backend._assumptions
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_assume(object(c),false)" in ds["_ds_assume"]


def test_interaction_atoms():
    """Test initialization of the logging module."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)
    id_control = id(backend._ctl)
    symbol = parse_term("new")

    backend.add_atom("new")
    assert symbol in backend._atoms
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_all(new)" in ds["_ds_cautious"]
    assert "_clinguin_atom(new)" in ds["_ds_atom"]
    assert id(backend._ctl) != id_control  # Ensure ctl is new

    backend.clear_atoms()
    assert symbol not in backend._atoms


def test_interaction_rules():
    """Test interaction with dynamic rules."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)

    rule = "object(e):-object(c)."
    backend.add_rule(rule)
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_rule('object(e):-object(c).',active)" in ds["_ds_rule"]
    backend.add_assumption("object(c)", "true")
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_all(object(c))" in ds["_ds_cautious"]
    assert "_all(object(e))" in ds["_ds_cautious"]

    backend.deactivate_rule(rule)
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_rule('object(e):-object(c).',inactive)" in ds["_ds_rule"]
    assert "_any(object(e))" not in ds["_ds_brave"]
    backend.activate_rule(rule)
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_rule('object(e):-object(c).',active)" in ds["_ds_rule"]
    assert "_all(object(e))" in ds["_ds_cautious"]

    # Without incremental
    rule = "object(f):-object(c)."
    backend.add_rule(rule, False)
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_rule('object(f):-object(c).',active)" in ds["_ds_rule"]
    assert "_clinguin_rule('object(e):-object(c).',active)" in ds["_ds_rule"]
    assert "_all(object(e))" in ds["_ds_cautious"]

    backend.deactivate_rule("object(f):-object(c).")
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_rule('object(f):-object(c).',inactive)" in ds["_ds_rule"]
    assert "_any(object(f))" not in ds["_ds_brave"]


def test_dynamic_rule_hash_is_stable_when_active_state_changes():
    rule = DynamicRule("object(e).", "external")
    rules = {rule}

    rule.is_active = False

    assert rule in rules


def test_explanation():
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)

    # Initially, there should be no explanation
    backend.add_rule("{object(e)}.", False)
    backend.add_rule("active.", False)
    backend.add_rule(":-object(e), object(c), active.", False)
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_explanation" not in ds["_ds_explanation"]
    assert "_any(object(e))" in ds["_ds_brave"]
    assert "_all(object(e))" not in ds["_ds_cautious"]
    backend.add_assumption("object(c)", "true")
    backend.add_assumption("object(a)", "true")  # Just extra to make sure not included
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_all(object(c))" in ds["_ds_cautious"]
    assert "_clinguin_unsat" not in ds["_ds_unsat"]

    backend.add_assumption("object(e)", "true")
    backend.explain()
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_explanation" in ds["_ds_explanation"]
    assert "_clinguin_explanation(object(e))" in ds["_ds_explanation"]
    assert "_clinguin_explanation(object(c))" in ds["_ds_explanation"]
    assert "_clinguin_explanation(object(a))" not in ds["_ds_explanation"]

    backend.remove_assumption("object(e)")
    with pytest.raises(RuntimeError):
        # SAT should give error
        backend.explain()

    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_explanation" not in ds["_ds_explanation"]
    assert "_all(object(e))" not in ds["_ds_cautious"]


def test_explanation_signature():
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)

    # Initially, there should be no explanation
    backend.add_rule("object(e).", False)
    backend.add_atom("active")  # Add rule does not work since it is added with an external in the body
    backend.add_rule(":-object(e), active.", False)
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_unsat" in ds["_ds_unsat"]

    backend._explain([("active", 0)])
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_explanation" in ds["_ds_explanation"]
    assert "_clinguin_explanation(active)" in ds["_ds_explanation"]


def test_basic_interaction_externals():
    """Test interaction with external atoms."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)

    assert "on" in backend._externals.keys()
    assert backend._externals["on"] == ExternalType.Free
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_external(on,free)" in ds["_ds_external"]
    assert "_all(on)" not in ds["_ds_cautious"]
    assert "_any(on)" not in ds["_ds_brave"]

    backend._set_external(parse_term("on"), ExternalType.True_)
    backend._outdate()
    assert backend._externals["on"] == ExternalType.True_
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_external(on,true)" in ds["_ds_external"]
    assert "_all(on)" in ds["_ds_cautious"]

    backend.set_external("on", "false")
    assert backend._externals["on"] == ExternalType.False_
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_external(on,false)" in ds["_ds_external"]
    assert "_anyl(on)" not in ds["_ds_brave"]

    backend.set_external("on", "free")
    assert backend._externals["on"] == ExternalType.Free
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_external(on,free)" in ds["_ds_external"]
    assert "_all(on)" not in ds["_ds_cautious"]
    assert "_any(on)" in ds["_ds_brave"]

    backend.set_external("on", "release")
    assert backend._externals["on"] == ExternalType.Release
    ds = backend._ds_constructor.get_domain_state_dict()
    assert "_clinguin_external(on,release)" in ds["_ds_external"]
    assert "_all(on)" not in ds["_ds_cautious"]
    assert "_any(on)" not in ds["_ds_brave"]

    # backend.set_external("on", "release")
    # assert backend._externals["on"] == ExternalType.False_
    # ds = backend._ds_constructor.get_domain_state_dict()
    # assert "_clinguin_external(on,false)" in ds["_ds_external"]
    # assert "_all(on)" not in ds["_ds_brave"]


def test_basic_interaction():
    """Test initialization of the logging module."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)
    backend.get()
    assert backend._model is not None
    assert len(backend._model) == 3
    assert backend._unsat_core is None
    assert backend._handler is None
    assert backend._iterator is None

    backend.next_solution()
    assert backend._model is not None
    assert backend._handler is not None
    assert backend._iterator is not None
    assert len(backend._assumptions) == 0

    backend.select()
    assert len(backend._assumptions) == 3
    assert backend._handler is None
    assert backend._iterator is None


def test_ds():
    """Test initialization of the logging module."""
    args = BackendArgs(domain_files=["tests/data/encoding.lp"], ui_files=["tests/data/ui.lp"])
    backend = ClingoBackend(args)
    ds = backend._ds_constructor.get_domain_state_dict()
    # Check all expected keys exist
    expected_keys = [
        "_ds_context",
        "_ds_constants",
        "_ds_browsing",
        "_ds_cautious_optimal",
        "_ds_brave_optimal",
        "_ds_cautious",
        "_ds_brave",
        "_ds_model",
        "_ds_opt",
        "_ds_unsat",
        "_ds_assume",
        "_ds_atom",
        "_ds_external",
    ]
    for key in expected_keys:
        assert key in ds

    # Check values for some keys (order may change)
    assert set(ds["_ds_cautious_optimal"]) == {"_all_opt(object(a))", "_all_opt(object(b))"}
    assert set(ds["_ds_brave_optimal"]) == {
        "_any_opt(object(a))",
        "_any_opt(object(b))",
        "_any_opt(object(c))",
        "_any_opt(object(d))",
    }
    assert set(ds["_ds_cautious"]) == {"_all(object(a))", "_all(object(b))"}
    assert set(ds["_ds_brave"]) == {
        "_any(object(a))",
        "_any(object(b))",
        "_any(object(c))",
        "_any(object(d))",
    }
    assert set(ds["_ds_model"]) == {
        "object(a)",
        "object(b)",
        "object(c)",
        "_clinguin_model(object(a))",
        "_clinguin_model(object(b))",
        "_clinguin_model(object(c))",
    }

    assert ds["_ds_opt"] == ["_clinguin_cost(())"]
    assert ds["_ds_unsat"] == []
    assert ds["_ds_assume"] == []
    assert ds["_ds_external"] == ["_clinguin_external(on,free)"]
