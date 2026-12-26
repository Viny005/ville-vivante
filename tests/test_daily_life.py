import json
import tempfile
import unittest
from copy import deepcopy
from pathlib import Path

from tools.daily_life import DAY, available, in_window, interact, start_day
from tools.mission_runtime import MissionRuntime, new_state
from tools.save_store import SaveStore, decode

DATA = Path(__file__).parents[1] / 'content' / 'mission_proposals.json'


class DailyLifeTests(unittest.TestCase):
    def setUp(self):
        self.catalog = json.loads(DATA.read_text(encoding='utf-8'))
        self.rt = MissionRuntime(self.catalog)
        self.initial = new_state(300)
        self.shop = interact(self.rt, self.initial, 'move', 'boutique')

    def test_wait_past_midnight(self):
        nxt = interact(self.rt, self.initial, 'wait', 16 * 60)
        self.assertEqual(divmod(nxt['world']['minute'], DAY), (1, 60))
        self.assertEqual(self.initial['world'], start_day())

    def test_invalid_moves_and_time(self):
        for action, arg in [('wait', True), ('wait', -1), ('wait', 0),
                            ('wait', 1.2), ('wait', DAY + 1), ('move', 'inconnu')]:
            with self.subTest(arg=arg), self.assertRaises(ValueError):
                interact(self.rt, self.initial, action, arg)

    def test_night_hours(self):
        for h, open_now in [(20, False), (21, True), (23, True), (0, True), (2, False)]:
            self.assertIs(in_window(h * 60, 21 * 60, 2 * 60), open_now)

    def test_opening_inclusive_closing_exclusive(self):
        for minute, ok in [(479, False), (480, True), (1079, True), (1080, False)]:
            self.shop['world']['minute'] = minute
            if ok:
                self.assertEqual(interact(self.rt, self.shop, 'buy', 'carnet')['wallet'], 0)
            else:
                with self.assertRaisesRegex(ValueError, 'closed'):
                    interact(self.rt, self.shop, 'buy', 'carnet')

    def test_purchase_is_atomic(self):
        paid = interact(self.rt, self.shop, 'buy', 'stylo')
        self.assertEqual(self.shop['world']['inventory'], {})
        self.assertEqual(paid['wallet'], 200)
        copy = deepcopy(paid)
        for arg in ('carnet', 'inconnu', []):
            with self.assertRaises(ValueError):
                interact(self.rt, paid, 'buy', arg)
        self.assertEqual(copy, paid)
        with self.assertRaises(ValueError):
            interact(self.rt, self.initial, 'buy', 'stylo')
        paid = interact(self.rt, paid, 'buy', 'stylo')
        self.assertEqual(paid['world']['inventory'], {'stylo': 2})

    def test_routine_changes_location(self):
        self.assertFalse(available(self.shop['world'], 'bea'))
        lunch = interact(self.rt, self.shop, 'wait', 180)
        self.assertTrue(available(lunch['world'], 'bea'))
        after = interact(self.rt, lunch, 'wait', 60)
        self.assertFalse(available(after['world'], 'bea'))
        self.assertTrue(available(interact(self.rt, after, 'move', 'atelier')['world'], 'bea'))

    def test_person_mission_gate_reopens_without_lost_progress(self):
        m = self.catalog[0]
        m['nodes']['a']['requires_person'] = 'sam'
        rt = MissionRuntime(self.catalog)
        state = rt.apply(self.initial, m['id'], 'accept')
        state = rt.apply(state, m['id'], 'advance', 'a')
        state = interact(rt, state, 'move', 'portail')
        state = interact(rt, state, 'wait', 10 * 60)
        with self.assertRaisesRegex(ValueError, 'unavailable'):
            rt.apply(state, m['id'], 'advance', 'end')
        state = rt.apply(state, m['id'], 'suspend')
        state = interact(rt, state, 'wait', 12 * 60)
        state = rt.apply(state, m['id'], 'resume')
        paid = rt.apply(state, m['id'], 'advance', 'end')
        self.assertEqual(paid['wallet'], 300 + m['reward_fcfa'])

    def test_unknown_person_rejected(self):
        self.catalog[0]['nodes']['a']['requires_person'] = 'inconnu'
        with self.assertRaises(ValueError):
            MissionRuntime(self.catalog)

    def test_migration_preserves_progress_and_backup(self):
        legacy = {'version': 1, 'state': {'wallet': 123, 'missions': {
            self.catalog[0]['id']: {'status': 'suspended', 'node': 'b'}}}}
        with tempfile.TemporaryDirectory() as folder:
            store = SaveStore(folder, self.rt)
            path, backup = store.paths(2)
            path.write_text(json.dumps(legacy))
            state, restored = store.load(2)
            self.assertFalse(restored)
            self.assertEqual(state, {**legacy['state'], 'world': start_day()})
            store.save(2, state)
            self.assertEqual(json.loads(backup.read_text()), legacy)
            self.assertEqual(json.loads(path.read_text())['version'], 2)
            path.write_bytes(b'{')
            self.assertEqual(store.load(2), (state, True))

    def test_roundtrip_world(self):
        state = interact(self.rt, self.shop, 'buy', 'carnet')
        state = interact(self.rt, state, 'wait', 911)
        with tempfile.TemporaryDirectory() as folder:
            store = SaveStore(folder, self.rt)
            store.save(3, state)
            self.assertEqual(store.load(3), (state, False))

    def test_corrupt_world_rejected(self):
        for patch in [{'minute': True}, {'minute': -1}, {'place': 'inconnu'},
                      {'inventory': {'stylo': -5}}, {'inventory': {'inconnu': 2}},
                      {'inventory': {'stylo': False}}, {'other': 123}]:
            s = new_state()
            s['world'].update(patch)
            with self.assertRaises(ValueError):
                decode(json.dumps({'version': 2, 'state': s}), self.rt)
