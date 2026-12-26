import copy
import json
import unittest
from pathlib import Path
from tools.mission_validator import validate

class MissionTests(unittest.TestCase):
    def setUp(self):
        self.data=json.loads((Path(__file__).parents[1]/'content/mission_proposals.json').read_text())
    def test_valid(self): self.assertEqual(validate(self.data), [])
    def test_duplicate(self): self.assertTrue(validate(self.data+[copy.deepcopy(self.data[0])]))
    def test_missing_target(self):
        self.data[0]['nodes']['start']['next']=['absent']; self.assertTrue(validate(self.data))
    def test_dead_end(self):
        self.data[0]['nodes']['a']['next']=['a']; self.assertTrue(validate(self.data))
    def test_choice(self):
        self.data[0]['nodes']['start']['next']=['a','a']; self.assertTrue(validate(self.data))
    def test_negative_reward(self):
        self.data[0]['reward_fcfa']=-1; self.assertTrue(validate(self.data))
    def test_boolean_reward(self):
        self.data[0]['reward_fcfa']=True; self.assertTrue(validate(self.data))
    def test_unreachable(self):
        self.data[0]['nodes']['orphan']={'kind':'success','next':[]}; self.assertTrue(validate(self.data))
