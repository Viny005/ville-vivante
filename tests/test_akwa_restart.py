"""Run from the repository root with unittest discovery."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


def session(directory, phase):
    from tools.daily_life import interact
    from tools.mission_runtime import MissionRuntime, new_state
    from tools.save_store import SaveStore

    catalog = json.loads((ROOT / "content/mission_proposals.json").read_text(encoding="utf-8"))
    runtime = MissionRuntime(catalog)
    mid = catalog[0]["id"]
    store = SaveStore(directory, runtime)
    if phase == "earn":
        state = new_state()
        for action, target in [("accept", None), ("advance", "a"), ("advance", "end")]:
            state = runtime.apply(state, mid, action, target)
        store.save(1, state)
        return
    state, recovery = store.load(1)
    if phase == "buy":
        state = interact(runtime, state, "move", "boutique")
        state = interact(runtime, state, "buy", "carnet")
        store.save(1, state)
        return
    try:
        runtime.apply(state, mid, "accept")
    except ValueError:
        pass
    else:
        raise AssertionError("completed mission accepted again")
    print(json.dumps([state["wallet"], state["world"], recovery, state["missions"][mid]["status"]]))


class RestartTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.directory = tmp.name
        self.run_phase("earn")
        self.run_phase("buy")

    def run_phase(self, phase):
        return subprocess.check_output(
            [sys.executable, str(Path(__file__).resolve()), self.directory, phase],
            cwd=ROOT, text=True, timeout=15)

    def test_purchase_survives_two_restarts(self):
        for _ in range(2):
            self.assertEqual(json.loads(self.run_phase("read")), [
                1200, {"minute": 540, "place": "boutique", "inventory": {"carnet": 1}},
                False, "completed"])

    def test_corruption_restores_consistent_pre_purchase_snapshot(self):
        (Path(self.directory) / "slot-1.json").write_bytes(b'{"version":')
        self.assertEqual(json.loads(self.run_phase("read")), [
            1500, {"minute": 540, "place": "rue", "inventory": {}}, True, "completed"])


if __name__ == "__main__":
    sys.path.insert(0, str(ROOT))
    if len(sys.argv) == 3 and sys.argv[2] in {"earn", "buy", "read"}:
        session(*sys.argv[1:])
    else:
        unittest.main()
