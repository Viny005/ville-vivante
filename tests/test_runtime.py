import json
import unittest
from pathlib import Path
from tools.mission_runtime import MissionRuntime, new_state


class RuntimeTests(unittest.TestCase):
    def setUp(self):
        self.defs = json.loads((Path(__file__).parents[1]/'content/mission_proposals.json').read_text())
        self.runtime = MissionRuntime(self.defs)
        self.mid = self.defs[0]['id']
        self.state = new_state(100)

    def apply(self, action, target=None):
        self.state = self.runtime.apply(self.state, self.mid, action, target)

    def test_completion(self):
        self.apply('accept'); self.apply('advance', 'a'); self.apply('advance', 'end')
        self.assertEqual(self.state['wallet'], 1600)
        self.assertEqual(self.state['missions'][self.mid]['status'], 'completed')

    def test_no_double_reward_after_reload(self):
        self.apply('accept'); self.apply('advance', 'b'); self.apply('advance', 'end')
        self.state = json.loads(json.dumps(self.state))
        for action in ('accept', 'advance', 'resume'):
            with self.assertRaises(ValueError): self.apply(action, 'end')
        self.assertEqual(self.state['wallet'], 1600)

    def test_suspend_resume(self):
        self.apply('accept'); self.apply('advance', 'a'); self.apply('suspend')
        with self.assertRaises(ValueError): self.apply('advance', 'end')
        self.apply('resume'); self.apply('advance', 'end')
        self.assertEqual(self.state['wallet'], 1600)

    def test_retry(self):
        self.apply('accept'); self.apply('advance', 'a'); self.apply('advance', 'retry'); self.apply('advance', 'start')
        self.assertEqual(self.state['wallet'], 100)
        self.apply('advance', 'b'); self.apply('advance', 'end')
        self.assertEqual(self.state['wallet'], 1600)

    def test_invalid_transition_unchanged(self):
        self.apply('accept'); before = json.dumps(self.state)
        with self.assertRaises(ValueError): self.apply('advance', 'end')
        self.assertEqual(json.dumps(self.state), before)

    def test_pure_transition(self):
        original = self.state
        self.apply('accept')
        self.assertEqual(original, new_state(100))

    def test_invalid_balance(self):
        for balance in (-1, True, 1.5):
            with self.assertRaises(ValueError): new_state(balance)
