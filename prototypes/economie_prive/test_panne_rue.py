import os
import tempfile
import unittest
from unittest.mock import patch

from tools.mission_runtime import MissionRuntime, new_state
from tools.save_store import SaveStore


class PaiementTest(unittest.TestCase):
    def test_panne_apres_rotation(self):
        with tempfile.TemporaryDirectory(dir=".") as dossier:
            runtime = MissionRuntime([])
            store = SaveStore(dossier, runtime)
            store.save(1, new_state(100))
            store.save(1, new_state(70))
            principal, secours = store.paths(1)
            remplacer = os.replace

            def panne(source, cible):
                if cible == principal:
                    raise OSError("panne simulée")
                remplacer(source, cible)

            with patch("tools.save_store.os.replace", side_effect=panne):
                with self.assertRaisesRegex(OSError, "panne simulée"):
                    store.save(1, new_state(20))
            self.assertEqual(secours.read_bytes(), principal.read_bytes())
            self.assertFalse(list(principal.parent.glob(".save-*")))
            reprise = SaveStore(dossier, runtime)
            self.assertEqual(reprise.load(1), (new_state(70), False))
            reprise.save(1, new_state(20))
            self.assertEqual(reprise.load(1), (new_state(20), False))
