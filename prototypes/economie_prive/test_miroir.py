"""Run from repository root: python -m unittest prototypes.economie_prive.test_miroir"""
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from tools.daily_life import interact
from tools.mission_runtime import new_state
from tools.save_store import SaveStore, atomic_write


class MirrorTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.store = SaveStore(tmp.name, None)  # No mission records in this fixture.
        self.primary, self.backup = self.store.paths(1)
        self.mirror = self.primary.with_suffix('.mirror')
        self.before = interact(None, new_state(1500), 'move', 'boutique')
        self.after = interact(None, self.before, 'buy', 'carnet')
        self.store.save(1, self.before)
        self.assertTrue(self.store.save_protected(1, self.after))

    def test_purchase_survives_restart(self):
        self.primary.write_bytes(b'{')
        result = subprocess.check_output([sys.executable, '-c', """
import sys
from tools.save_store import SaveStore
state, restored = SaveStore(sys.argv[1], None).load(1)
print(restored, state['wallet'], state['world']['inventory']['carnet'])
""", str(self.primary.parent)], text=True, timeout=15)
        self.assertEqual(result.strip(), 'True 1200 1')
        with self.assertRaises(ValueError):
            self.store.save_protected(1, self.before)

    def test_two_corrupt_files(self):
        self.primary.write_bytes(b'{')
        self.mirror.write_bytes(b'{')
        self.assertEqual(self.store.load(1), (self.before, True))

    def test_normal_save_invalidates_mirror(self):
        self.store.save(1, self.before)
        self.assertFalse(self.mirror.exists())
        self.primary.unlink()
        self.assertEqual(self.store.load(1), (self.after, True))

    def test_failed_mirror_does_not_repeat_purchase(self):
        def write(path, raw):
            if path == self.mirror:
                raise OSError('disk full')
            atomic_write(path, raw)
        second = interact(None, self.after, 'buy', 'stylo')
        with patch('tools.save_store.atomic_write', side_effect=write):
            self.assertFalse(self.store.save_protected(1, second))
        self.assertEqual(self.store.load(1), (second, False))
        self.assertFalse(self.mirror.exists())
        self.primary.unlink()
        self.assertEqual(self.store.load(1), (self.after, True))

    def test_invalid_input_preserves_mirror(self):
        with self.assertRaises(ValueError):
            self.store.save_protected(1, dict(self.after, wallet=-1))
        self.assertEqual(self.mirror.read_bytes(), self.primary.read_bytes())

    def test_first_purchase_and_slot_isolation(self):
        self.assertTrue(self.store.save_protected(2, self.after))
        primary, backup = self.store.paths(2)
        self.assertFalse(backup.exists())
        primary.unlink()
        self.assertEqual(self.store.load(2), (self.after, True))
        self.assertEqual(self.store.load(1), (self.after, False))
        with self.assertRaises(FileNotFoundError):
            self.store.load(3)

    def test_primary_failure_keeps_last_purchase(self):
        def write(path, raw):
            if path == self.primary:
                raise OSError('interrupted replacement')
            atomic_write(path, raw)
        with patch('tools.save_store.atomic_write', side_effect=write):
            with self.assertRaises(OSError):
                self.store.save_protected(1, self.before)
        self.assertEqual(self.store.load(1), (self.after, False))
        self.primary.unlink()
        self.assertEqual(self.store.load(1), (self.after, True))
