"""Adapter for the illustrated Akwa mission and the common Python runtime."""
import json
from pathlib import Path

from tools.mission_runtime import MissionRuntime

ROOT = Path(__file__).resolve().parents[1]
SCENE = ROOT / 'prototypes/akwa/contenu/akwa.json'


def to_definition(scene):
    """Build the mission from one dialogue source. No duplicated path table."""
    script = scene['mission']
    steps, payouts = {}, set()
    for entry in script['nodes']:
        key = entry['id']
        if key in steps or entry['speaker'] not in scene['people']:
            raise ValueError('duplicate entry or missing character')
        if sum(field in entry for field in ('end', 'choices', 'target')) != 1:
            raise ValueError('invalid step type')
        if 'end' in entry:
            end = entry['end']
            if (end['contact'] not in scene['people'] or end['point'] not in scene['points']
                    or end['item'] not in scene['items'] or type(end['fcfa']) is not int):
                raise ValueError('invalid outcome')
            payouts.add(end['fcfa'])
            targets = []
        elif 'target' in entry:
            if entry['target'] not in scene['points']:
                raise ValueError('unknown landmark')
            targets = [entry['to']]
        else:
            targets = [option['to'] for option in entry['choices']]
            if not targets:
                raise ValueError('choice without destination')
        kind = 'success' if not targets else 'choice' if len(targets) > 1 else 'step'
        steps[key] = {'kind': kind, 'text': entry['text'], 'next': targets}
        if 'requires_person' in entry:
            steps[key]['requires_person'] = entry['requires_person']
    if len(payouts) != 1:
        raise ValueError('the reference runtime requires a single payout')
    return {'id': script['id'], 'zone': scene['zone']['name'], 'title': script['title'],
            'status': 'proposal', 'start': script['start'], 'nodes': steps,
            'reward_fcfa': payouts.pop()}


def load_runtime():
    catalog = json.loads((ROOT / 'content/mission_proposals.json').read_text(encoding='utf-8'))
    scene = json.loads(SCENE.read_text(encoding='utf-8'))
    return MissionRuntime([*catalog, to_definition(scene)])


if __name__ == '__main__':
    print('Missions validées', ', '.join(load_runtime().definitions))
