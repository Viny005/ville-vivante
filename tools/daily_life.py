"""Daily routines for the Akwa scenario. All hours and prices are fictional."""
from copy import deepcopy

DAY = 24 * 60
PLACES = ('portail', 'boutique', 'atelier', 'rue')
# Daily intervals are half-open. A closing time before opening means overnight.
SHOPS = {'boutique': (8 * 60, 18 * 60, {'carnet': 300, 'stylo': 100})}
ROUTINES = {
    'sam': [('portail', 7 * 60, 19 * 60)],
    'bea': [('atelier', 8 * 60, 12 * 60), ('boutique', 12 * 60, 13 * 60),
            ('atelier', 13 * 60, 18 * 60)],
    'lise': [('rue', 8 * 60, 17 * 60)],
}


def start_day():
    return {'minute': 9 * 60, 'place': 'rue', 'inventory': {}}


def validate_world(world):
    if not isinstance(world, dict) or set(world) != {'minute', 'place', 'inventory'}:
        raise ValueError('invalid world')
    if type(world['minute']) is not int or world['minute'] < 0 or world['place'] not in PLACES:
        raise ValueError('invalid minute or place')
    items = world['inventory']
    if not isinstance(items, dict) or any(
        item not in SHOPS['boutique'][2] or type(count) is not int or count < 1
        for item, count in items.items()
    ):
        raise ValueError('invalid inventory')


def in_window(minute, start, end):
    return (minute - start) % DAY < (end - start) % DAY


def available(world, person):
    validate_world(world)
    if not isinstance(person, str) or person not in ROUTINES:
        raise ValueError('unknown person')
    return any(world['place'] == place and in_window(world['minute'], begin, end)
               for place, begin, end in ROUTINES[person])


def interact(runtime, state, action, value):
    """Apply one action to a copy, including wallet and inventory together."""
    from tools.save_store import validate_state
    validate_state(state, runtime)
    changed = deepcopy(state)
    world = changed['world']
    if action == 'move' and value in PLACES:
        world['place'] = value
    elif action == 'wait' and type(value) is int and 0 < value <= DAY:
        world['minute'] += value
    elif action == 'buy' and world['place'] in SHOPS and isinstance(value, str):
        begin, end, prices = SHOPS[world['place']]
        if not in_window(world['minute'], begin, end):
            raise ValueError('shop closed')
        if value not in prices or prices[value] > changed['wallet']:
            raise ValueError('purchase refused')
        changed['wallet'] -= prices[value]
        items = world['inventory']
        items[value] = items.get(value, 0) + 1
    else:
        raise ValueError('invalid action or destination')
    return changed
