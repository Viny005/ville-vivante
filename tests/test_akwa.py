import json
import tempfile
import unittest

from tools.akwa import load_runtime, to_definition, SCENE
from tools.daily_life import interact
from tools.mission_runtime import new_state
from tools.save_store import SaveStore


class AkwaTests(unittest.TestCase):
    def test_both_endings_and_unique_reward_after_reload(self):
        rt = load_runtime()
        mid = 'akwa_devant'
        for choice, end in [('cadrage', 'image'), ('enseigne', 'papier')]:
            with self.subTest(end=end), tempfile.TemporaryDirectory() as folder:
                store = SaveStore(folder, rt)
                state = rt.apply(new_state(), mid, 'accept')
                for target in ('hauteur', 'entree', 'samuel'):
                    state = rt.apply(state, mid, 'advance', target)
                with self.assertRaisesRegex(ValueError, 'unavailable'):
                    rt.apply(state, mid, 'advance', 'arrivee')
                state = interact(rt, state, 'move', 'portail')
                state = rt.apply(state, mid, 'advance', 'arrivee')
                store.save(1, rt.apply(state, mid, 'suspend'))
                state = rt.apply(store.load(1)[0], mid, 'resume')
                for target in (choice, end):
                    state = rt.apply(state, mid, 'advance', target)
                store.save(1, state)
                saved, _ = store.load(1)
                self.assertEqual(saved['missions'][mid], {'node': end, 'status': 'completed'})
                self.assertEqual(saved['wallet'], 1500)
                with self.assertRaises(ValueError):
                    rt.apply(saved, mid, 'advance', end)

    def test_inconsistent_rewards_rejected(self):
        scene = json.loads(SCENE.read_text(encoding='utf-8'))
        scene['mission']['nodes'][-1]['end']['fcfa'] = 1
        with self.assertRaises(ValueError):
            to_definition(scene)

    def test_missing_landmark_rejected(self):
        scene = json.loads(SCENE.read_text(encoding='utf-8'))
        del scene['points']['tour']
        with self.assertRaises(ValueError):
            to_definition(scene)
