"""Pure reference transitions; callers persist the entire returned state atomically."""
from copy import deepcopy
from tools.mission_validator import validate
from tools.save_store import validate_state
from tools.daily_life import available, start_day


def new_state(balance=0):
    if type(balance) is not int or balance < 0:
        raise ValueError('invalid balance')
    return {'wallet': balance, 'missions': {}, 'world': start_day()}


class MissionRuntime:
    def __init__(self, definitions):
        if validate(definitions):
            raise ValueError('invalid definitions')
        self.definitions = {m['id']: deepcopy(m) for m in definitions}

    def apply(self, state, mission_id, action, target=None):
        """Return a new snapshot; rejection leaves input untouched. Single writer only."""
        validate_state(state, self)
        if not isinstance(mission_id, str) or mission_id not in self.definitions:
            raise ValueError('unknown mission')
        m = self.definitions[mission_id]
        result = deepcopy(state)
        records = result['missions']
        record = records.get(mission_id)
        if action == 'accept' and record is None:
            if any(records.get(dep, {}).get('status') != 'completed' for dep in m.get('prerequisites', [])):
                raise ValueError('prerequisites not completed')
            records[mission_id] = {'status': 'active', 'node': m['start']}
            if m['nodes'][m['start']]['kind'] == 'success':
                records[mission_id]['status'] = 'completed'
                result['wallet'] += m['reward_fcfa']
            return result
        if record is None:
            raise ValueError('mission not accepted')
        status = record['status']
        if action == 'suspend' and status == 'active':
            record['status'] = 'suspended'
        elif action == 'resume' and status == 'suspended':
            record['status'] = 'active'
        elif action == 'advance' and status == 'active':
            if target not in m['nodes'][record['node']]['next']:
                raise ValueError('invalid transition')
            person = m['nodes'][record['node']].get('requires_person')
            if person and not available(state['world'], person):
                raise ValueError('person unavailable here or now')
            record['node'] = target
            if m['nodes'][target]['kind'] == 'success':
                record['status'] = 'completed'
                result['wallet'] += m['reward_fcfa']
        else:
            raise ValueError('invalid action for current status')
        return result
