"""Engine-independent mission graph validation; no third-party dependencies."""
import json
import re
import sys
from tools.daily_life import ROUTINES


def valid_id(value):
    return isinstance(value, str) and re.fullmatch(r'[a-z][a-z0-9_]*', value) is not None


def id_list(value):
    return isinstance(value, list) and all(valid_id(x) for x in value) and len(set(value)) == len(value)


def validate(missions):
    if not isinstance(missions, list):
        return ['missions must be a list']
    errors, dependencies = [], {}
    required = {'id', 'zone', 'title', 'status', 'start', 'reward_fcfa', 'nodes'}
    for ix, m in enumerate(missions):
        if not isinstance(m, dict) or not required <= m.keys():
            errors.append(f'mission[{ix}]: missing fields or invalid object')
            continue
        mid = m['id']
        if not valid_id(mid) or mid in dependencies:
            errors.append(f'mission[{ix}]: invalid or duplicate ID')
            continue
        prereqs = m.get('prerequisites', [])
        if not id_list(prereqs):
            errors.append(f'{mid}: invalid prerequisites')
            prereqs = []
        dependencies[mid] = prereqs
        if not all(isinstance(m[k], str) and m[k].strip() for k in ('zone', 'title', 'status')):
            errors.append(f'{mid}: invalid metadata')
        if type(m['reward_fcfa']) is not int or m['reward_fcfa'] < 0:
            errors.append(f'{mid}: invalid reward')
        nodes, start = m['nodes'], m['start']
        if not isinstance(nodes, dict) or not valid_id(start) or start not in nodes:
            errors.append(f'{mid}: invalid nodes or missing start')
            continue
        graph_valid = True
        for key, node in nodes.items():
            label = f'{mid}/{key}'
            if not valid_id(key) or not isinstance(node, dict) or not {'kind','next','text'} <= node.keys():
                errors.append(f'{label}: malformed node')
                graph_valid = False
                continue
            targets, kind = node['next'], node['kind']
            if not id_list(targets) or kind not in ('step', 'choice', 'success', 'retry'):
                errors.append(f'{label}: invalid kind or targets')
                graph_valid = False
                continue
            if not isinstance(node['text'], str) or not node['text'].strip():
                errors.append(f'{label}: missing text')
            if 'requires_person' in node:
                person = node['requires_person']
                if not valid_id(person) or person not in ROUTINES or kind == 'success':
                    errors.append(f'{label}: invalid person requirement')
            if kind == 'success' and targets:
                errors.append(f'{label}: terminal has exits')
            if kind == 'choice' and len(targets) < 2:
                errors.append(f'{label}: choice needs two distinct exits')
            for target in targets:
                if target not in nodes:
                    errors.append(f'{label}: unknown target {target}')
                    graph_valid = False
        if not graph_valid:
            continue
        seen, pending = set(), [start]
        while pending:
            key = pending.pop()
            if key in seen:
                continue
            seen.add(key)
            pending.extend(nodes[key]['next'])
        if seen != set(nodes):
            errors.append(f'{mid}: unreachable nodes')
        good = {k for k,n in nodes.items() if n['kind']=='success'}
        while True:
            expanded = good | {k for k,n in nodes.items() if any(t in good for t in n['next'])}
            if expanded == good:
                break
            good = expanded
        if seen - good:
            errors.append(f'{mid}: reachable nodes without path to success')
    for mid, prereqs in dependencies.items():
        for dep in prereqs:
            if dep not in dependencies:
                errors.append(f'{mid}: unknown prerequisite {dep}')
    # Iterative elimination avoids recursion limits on imported content.
    remaining = set(dependencies)
    while remaining:
        ready = {mid for mid in remaining if not (set(dependencies[mid]) & remaining)}
        if not ready:
            errors.append('cyclic prerequisites: ' + ', '.join(sorted(remaining)))
            break
        remaining -= ready
    return errors


def main():
    try:
        with open(sys.argv[1], encoding='utf-8') as f:
            errors = validate(json.load(f))
    except (OSError, ValueError, TypeError, KeyError, AttributeError, IndexError, RecursionError) as e:
        errors = [f'invalid input: {e}']
    for error in errors:
        print(error, file=sys.stderr)
    return int(bool(errors))


if __name__ == '__main__':
    sys.exit(main())
