import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from tools.mission_runtime import MissionRuntime, new_state
from tools.save_store import SaveStore, decode

class SaveTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        defs = json.loads((Path(__file__).parents[1]/'content/mission_proposals.json').read_text())
        self.runtime = MissionRuntime(defs)
        self.store = SaveStore(self.tmp.name, self.runtime)
        self.mid = defs[0]['id']

    def test_roundtrip_slots(self):
        for slot in (1,2,3):
            self.store.save(slot, new_state(slot))
        for slot in (1,2,3):
            self.assertEqual(self.store.load(slot), (new_state(slot), False))

    def test_corruption_fallback(self):
        self.store.save(1, new_state(1)); self.store.save(1, new_state(2))
        path, _ = self.store.paths(1); path.write_bytes(b'broken')
        self.assertEqual(self.store.load(1), (new_state(1), True))
        with self.assertRaises(ValueError): self.store.save(1, new_state(3))

    def test_failed_replace_preserves_primary(self):
        self.store.save(1, new_state(1))
        with patch('tools.save_store.os.replace', side_effect=OSError('failure')):
            with self.assertRaises(OSError): self.store.save(1, new_state(2))
        self.assertEqual(self.store.load(1), (new_state(1), False))
        self.assertFalse(list(Path(self.tmp.name).glob('.save-*')))

    def test_invalid_terminal(self):
        state = new_state(); state['missions'][self.mid] = {'node':'end','status':'active'}
        with self.assertRaises(ValueError): self.store.save(1,state)

    def test_invalid_slot(self):
        for slot in (0,4,True,'../x'):
            with self.assertRaises(ValueError): self.store.load(slot)

    def test_duplicate_keys(self):
        with self.assertRaises(ValueError): decode(b'{"version":1,"version":1,"state":{}}',self.runtime)

    def test_unknown_version(self):
        with self.assertRaises(ValueError): decode(b'{"version":99,"state":{}}',self.runtime)

    def test_reward_after_disk_reload(self):
        state = new_state()
        for action,target in [('accept',None),('advance','a'),('advance','end')]:
            state = self.runtime.apply(state,self.mid,action,target)
        self.store.save(1,state)
        restored,_ = self.store.load(1)
        with self.assertRaises(ValueError): self.runtime.apply(restored,self.mid,'accept')
        self.assertEqual(restored['wallet'],1500)
