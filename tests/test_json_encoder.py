from types import SimpleNamespace

from clinguin.server.json_encoder import JsonEncoder


def test_encode_builds_nested_json_compatible_ui():
    class FakeUIState:
        def get_elements(self):
            return [
                SimpleNamespace(id="child", parent="parent", type="button"),
                SimpleNamespace(id="parent", parent="root", type="div"),
                SimpleNamespace(id="orphan", parent="missing", type="span"),
            ]

        def get_attributes_grouped(self):
            return [("parent", [SimpleNamespace(id="class", key="class", value="panel")])]

        def get_whens_grouped(self):
            return [
                (
                    "child",
                    [
                        SimpleNamespace(
                            id="click",
                            event="click",
                            action="submit",
                            operation="save",
                        )
                    ],
                )
            ]

    encoded = JsonEncoder.encode(FakeUIState())

    assert encoded == {
        "ui": {
            "id": "root",
            "type": "root",
            "parent": "root",
            "attributes": [],
            "when": [],
            "children": [
                {
                    "id": "parent",
                    "type": "div",
                    "parent": "root",
                    "attributes": [{"id": "class", "key": "class", "value": "panel"}],
                    "when": [],
                    "children": [
                        {
                            "id": "child",
                            "type": "button",
                            "parent": "parent",
                            "attributes": [],
                            "when": [
                                {
                                    "id": "click",
                                    "event": "click",
                                    "action": "submit",
                                    "operation": "save",
                                }
                            ],
                            "children": [],
                        }
                    ],
                }
            ],
        }
    }
