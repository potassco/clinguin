"""
Module which contains the JsonEncoder
"""

import logging
import time
from typing import Any, Dict, Optional

import networkx as nx

log = logging.getLogger(__name__)
from ..utils.logging import log_time


class JsonEncoder:
    """
    The standard JSON encoder responsible for converting a UIState into a JSON hierarchy.
    """

    @classmethod
    def encode(cls, ui_state, ds_dict: Optional[Dict[str, Any]] = None) -> Dict[str, Any]:
        """
        Converts UIState and domain state dictionary to JSON.

        Arguments:
            ui_state: UIState
            ds_dict: Dictionary of domain state.

        Returns:
            A properly formatted JSON dictionary.
        """
        root: Dict[str, Any] = {
            "id": "root",
            "type": "root",
            "parent": "root",
            "attributes": [],
            "when": [],
            "children": [],
        }
        elements_dict: Dict[str, Dict[str, Any]] = {root["id"]: root}
        cls._generate_hierarchy(ui_state, root, elements_dict)

        if not ds_dict:
            return {"ui": root}
        return {"ui": root, "ds": ds_dict}

    @classmethod
    def _generate_hierarchy(
        cls, ui_state, hierarchy_root: Dict[str, Any], elements_dict: Dict[str, Dict[str, Any]]
    ) -> None:
        """
        Converts UIState into a nested JSON-compatible dictionary.
        It first gets all dependencies, orders the elements according to dependencies,
        and then adds for each element its attributes, whens, and children.
        Elements with undefined parents and their descendants are skipped.

        Arguments:
            ui_state: The UI state containing elements.
            hierarchy_root: The root dictionary of the hierarchy.
            elements_dict: Dictionary mapping element IDs to element dictionaries.
        """

        dependency = []
        elements_info = {}

        # Extract element dependencies
        for w in ui_state.get_elements():
            elements_info[w.id] = {"parent": w.parent, "type": w.type}
            dependency.append((w.id, w.parent))

        start_time = time.time()
        directed_graph = nx.DiGraph(dependency)
        order = list(reversed(list(nx.topological_sort(directed_graph))))
        log_time("  Topological sort", time.time() - start_time)

        start_time = time.time()
        attrs = ui_state.get_attributes_grouped()
        attrs = {a[0]: list(a[1]) for a in attrs}
        whens = ui_state.get_whens_grouped()
        whens = {a[0]: list(a[1]) for a in whens}
        log_time("  Grouping attributes and whens", time.time() - start_time)

        start_time = time.time()
        # Construct the element hierarchy
        for element_id in order:
            if str(element_id) == str(hierarchy_root["id"]):
                continue

            if element_id not in elements_info:
                log.debug(
                    f" The ID '{element_id}' was used as a parent in an elem/3 predicate, but could not be found!"
                )
                continue

            element_type = elements_info[element_id]["type"]
            parent = elements_info[element_id]["parent"]

            if str(parent) not in elements_dict:
                log.debug("Skipping element '%s': parent '%s' is not in the hierarchy.", element_id, parent)
                continue

            element = {
                "id": str(element_id),
                "type": str(element_type),
                "parent": str(parent),
                "attributes": [
                    {"id": str(a.id), "key": str(a.key), "value": str(a.value)} for a in attrs.get(element_id, [])
                ],
                "when": [
                    {
                        "id": str(w.id),
                        "event": str(w.event),
                        "action": str(w.action),
                        "operation": str(w.operation),
                    }
                    for w in whens.get(element_id, [])
                ],
                "children": [],
            }

            elements_dict[str(element_id)] = element
            elements_dict[str(parent)]["children"].append(element)
        log_time("  Constructing element hierarchy loop", time.time() - start_time)
