import copy
import json
import unittest
from pathlib import Path
from tools.mission_validator import validate
from tools.mission_runtime import MissionRuntime, new_state
from tools.save_store import validate_state


class PrerequisiteTests(unittest.TestCase):
    def setUp(self):
        self.defs = json.loads((Path(__file__).parents[1] / 'content/mission_proposals.json').read_text())
        self.first, self.second = (m['id'] for m in self.defs[:2])
        self.defs[1]['prerequisites'] = [self.first]

    def test_valid_dependency(self):
        self.assertEqual(validate(self.defs), [])

    def test_unknown_dependency(self):
        self.defs[1]['prerequisites'] = ['absent']
        self.assertTrue(validate(self.defs))

    def test_self_dependency(self):
        self.defs[0]['prerequisites'] = [self.first]
        self.assertTrue(validate(self.defs))

    def test_cycle(self):
        self.defs[0]['prerequisites'] = [self.second]
        self.assertTrue(validate(self.defs))

    def test_dependency_enforced(self):
        runtime = MissionRuntime(self.defs)
        state = new_state()
        with self.assertRaises(ValueError):
            runtime.apply(state, self.second, 'accept')
        for action, target in [('accept', None), ('advance', 'a'), ('advance', 'end')]:
            state = runtime.apply(state, self.first, action, target)
        state = runtime.apply(state, self.second, 'accept')
        self.assertEqual(state['missions'][self.second]['status'], 'active')

    def test_invalid_loaded_dependency(self):
        runtime = MissionRuntime(self.defs)
        state = new_state()
        state['missions'][self.second] = {'status': 'active', 'node': 'start'}
        with self.assertRaises(ValueError):
            validate_state(state, runtime)

    def test_malformed_content_rejected(self):
        for field, value in [('nodes', []), ('start', []), ('id', 42), ('prerequisites', [{}]), ('title', None)]:
            data = copy.deepcopy(self.defs)
            data[0][field] = value
            self.assertTrue(validate(data), field)
        self.assertTrue(validate({}))

    def test_malformed_node_rejected(self):
        for value in (None, {}, {'kind': 'step', 'next': [{}], 'text': 'a'}):
            data = copy.deepcopy(self.defs)
            data[0]['nodes']['a'] = value
            self.assertTrue(validate(data))

    def test_invalid_runtime_state(self):
        runtime = MissionRuntime(self.defs)
        state = {'wallet': 0, 'missions': {self.first: {'node': 'end', 'status': 'active'}}}
        with self.assertRaises(ValueError):
            runtime.apply(state, self.first, 'advance', 'end')

    def test_unknown_runtime_mission(self):
        with self.assertRaises(ValueError):
            MissionRuntime(self.defs).apply(new_state(), 'absent', 'accept')
