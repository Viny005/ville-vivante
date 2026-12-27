"""Versioned local mission snapshots; single writer, same-filesystem replacement."""
import json
import os
import tempfile
from pathlib import Path
from tools.daily_life import start_day, validate_world

MAX_BYTES = 1024 * 1024


def validate_state(state, runtime):
    if not isinstance(state, dict) or set(state) != {'wallet', 'missions', 'world'}:
        raise ValueError('invalid state fields')
    validate_world(state['world'])
    if type(state['wallet']) is not int or state['wallet'] < 0:
        raise ValueError('invalid wallet')
    if not isinstance(state['missions'], dict):
        raise ValueError('invalid missions')
    for mid, record in state['missions'].items():
        if mid not in runtime.definitions or not isinstance(record, dict) or set(record) != {'status', 'node'}:
            raise ValueError('invalid mission record')
        nodes = runtime.definitions[mid]['nodes']
        node, status = record['node'], record['status']
        if not isinstance(node, str) or node not in nodes or status not in ('active', 'suspended', 'completed'):
            raise ValueError('invalid mission state')
        if (status == 'completed') != (nodes[node]['kind'] == 'success'):
            raise ValueError('inconsistent terminal state')
        for dep in runtime.definitions[mid].get('prerequisites', []):
            dependency = state['missions'].get(dep)
            if not isinstance(dependency, dict) or dependency.get('status') != 'completed':
                raise ValueError('unmet prerequisite in saved state')


def decode(raw, runtime):
    if len(raw) > MAX_BYTES:
        raise ValueError('save too large')
    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError('duplicate key')
            result[key] = value
        return result
    obj = json.loads(raw, object_pairs_hook=unique)
    if not isinstance(obj, dict) or set(obj) != {'version', 'state'} or type(obj['version']) is not int or obj['version'] not in (1, 2):
        raise ValueError('unsupported save version')
    if obj['version'] == 1:
        old = obj['state']
        if not isinstance(old, dict) or set(old) != {'wallet', 'missions'}:
            raise ValueError('invalid legacy save')
        obj['state'] = {**old, 'world': start_day()}
    validate_state(obj['state'], runtime)
    return obj['state']


def read_raw(path):
    with path.open('rb') as f:
        return f.read(MAX_BYTES + 1)


def atomic_write(path, raw):
    fd, temp = tempfile.mkstemp(dir=path.parent, prefix='.save-')
    try:
        with os.fdopen(fd, 'wb') as f:
            f.write(raw)
            f.flush()
            os.fsync(f.fileno())
        os.replace(temp, path)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


class SaveStore:
    def __init__(self, directory, runtime):
        self.directory = Path(directory)
        self.runtime = runtime

    def paths(self, slot):
        if type(slot) is not int or slot not in (1, 2, 3):
            raise ValueError('invalid slot')
        return self.directory / f'slot-{slot}.json', self.directory / f'slot-{slot}.bak'

    def save(self, slot, state):
        self._save(slot, state, mirror=False)

    def save_protected(self, slot, state):
        """Return False if the primary committed but the extra copy failed.

        Do not repeat the transaction on False. The previous generation is
        still in .bak. Errors before the primary commit propagate normally.
        """
        return self._save(slot, state, mirror=True)

    def _save(self, slot, state, *, mirror):
        path, backup = self.paths(slot)
        validate_state(state, self.runtime)
        raw = json.dumps({'version': 2, 'state': state}, allow_nan=False).encode()
        decode(raw, self.runtime)
        self.directory.mkdir(parents=True, exist_ok=True)
        if path.exists():
            previous = read_raw(path)
            # Never overwrite an incompatible/corrupt primary implicitly.
            decode(previous, self.runtime)
            atomic_write(backup, previous)
        # A stale mirror must never supersede a newer .bak after a crash.
        replica = path.with_suffix('.mirror')
        replica.unlink(missing_ok=True)
        atomic_write(path, raw)
        if mirror:
            try:
                atomic_write(replica, raw)
            except OSError:
                return False
            return True

    def load(self, slot):
        path, backup = self.paths(slot)
        try:
            return decode(read_raw(path), self.runtime), False
        except (OSError, ValueError, RecursionError):
            try:
                return decode(read_raw(path.with_suffix('.mirror')), self.runtime), True
            except (OSError, ValueError, RecursionError):
                return decode(read_raw(backup), self.runtime), True
