#!/usr/bin/env python3
"""Small example workflow: validated results, ConfigMap state, explicit messages.

This is intentionally not a workflow engine. A failed/unknown send is reported;
there is no automatic crash recovery or promise of exactly-once side effects.
"""
import argparse
from copy import deepcopy
import json
import math
from pathlib import Path
import subprocess
import sys
import urllib.error

sys.path.insert(0, '/opt/egregon-example')
from native import request

CONFIG = json.loads(Path(__file__).with_name('config.json').read_text())
NS = CONFIG['namespace']
STATE_NAME = CONFIG['state_name']
COLLECTION = '/api/v1/namespaces/' + NS + '/configmaps'
STATE_PATH = COLLECTION + '/' + STATE_NAME
AGENTS = '/apis/egregon.ai/v1alpha1/namespaces/' + NS + '/agents/'


class InvalidResult(ValueError):
    pass


def object_fields(value, required):
    if not isinstance(value, dict) or set(value) != set(required):
        raise InvalidResult('Expected exactly these fields: ' + ', '.join(required))


def text(value, field):
    if not isinstance(value, str) or not value.strip():
        raise InvalidResult(field + ' must be a nonempty string')


def validate_request(value):
    object_fields(value, ['title', 'description', 'amount', 'budget_limit'])
    text(value['title'], 'title')
    text(value['description'], 'description')
    for key in ['amount', 'budget_limit']:
        n = value[key]
        if type(n) not in (int, float) or not math.isfinite(n) or n < 0:
            raise InvalidResult(key + ' must be a finite nonnegative number')


def validate_result(step, value, state):
    if step == 'intake':
        object_fields(value, ['category', 'summary'])
        if value['category'] not in ['equipment', 'software', 'other']:
            raise InvalidResult('category must be equipment, software or other')
        text(value['summary'], 'summary')
    elif step in ['budget', 'requirements']:
        object_fields(value, ['approved', 'reason'])
        if type(value['approved']) is not bool:
            raise InvalidResult('approved must be a boolean')
        text(value['reason'], 'reason')
        if step == 'budget' and value['approved'] != (state['request']['amount'] <= state['request']['budget_limit']):
            raise InvalidResult('budget decision contradicts amount and budget_limit')
    elif step == 'writer':
        object_fields(value, ['approved', 'summary'])
        if type(value['approved']) is not bool:
            raise InvalidResult('approved must be a boolean')
        text(value['summary'], 'summary')
        expected = all(state['results'][k]['approved'] for k in ['budget', 'requirements'])
        if value['approved'] != expected:
            raise InvalidResult('final decision must agree with both checks')
    else:
        raise InvalidResult('Unknown step: ' + step)


def cli(arguments):
    result = subprocess.run(['egregon'] + arguments, capture_output=True, text=True)
    if result.returncode:
        # Keep the original outcome visible; never turn an unknown result into a fresh automatic send.
        raise RuntimeError(result.stdout + result.stderr)
    return json.loads(result.stdout)


def message(role, state):
    target = request('GET', AGENTS + CONFIG['agents'][role])
    body = '@this\nWORKFLOW_STEP\n' + json.dumps({
        'step': role, 'task_id': state['task_id'], 'state_configmap': STATE_NAME,
        'request': state['request'], 'results': state['results'],
    }, ensure_ascii=False)
    return cli(['static/SendMessage', '--args', json.dumps({
        'namespace': NS, 'name': target['metadata']['name'], 'uid': target['metadata']['uid'], 'text': body,
    }, ensure_ascii=False)])


def require_actor(step):
    identity = request('POST', '/apis/authentication.k8s.io/v1/selfsubjectreviews', {
        'apiVersion': 'authentication.k8s.io/v1', 'kind': 'SelfSubjectReview',
    })
    if identity['status']['userInfo']['username'] != CONFIG['principals'][step]:
        raise InvalidResult('This agent is not the assigned ' + step + ' participant')


def read_state():
    cm = request('GET', STATE_PATH)
    return cm, json.loads(cm['data']['state.json'])


def start(envelope, result):
    require_actor('intake')
    # The intake Agent copies these values from the actual Queue input, never guesses an MCP name.
    object_fields(envelope, ['task_id', 'queue_mcp', 'payload'])
    text(envelope['task_id'], 'task_id')
    validate_request(envelope['payload'])
    mcp = envelope['queue_mcp']
    if not isinstance(mcp, dict) or mcp.get('kind') != 'Mcp' or mcp.get('namespace') != NS:
        raise InvalidResult('queue_mcp must be the actual namespaced Queue MCP from the input')
    for key in ['name', 'uid']:
        text(mcp.get(key), 'queue_mcp.' + key)
    state = {'task_id': envelope['task_id'], 'queue_mcp': mcp, 'request': envelope['payload'],
             'phase': 'reviewing', 'results': {'intake': result}}
    validate_result('intake', result, state)
    owner = request('GET', AGENTS + CONFIG['agents']['intake'])
    cm = {
        'apiVersion': 'v1', 'kind': 'ConfigMap',
        'metadata': {'name': STATE_NAME, 'namespace': NS,
                     'labels': {'examples.egregon.ai/workflow': CONFIG['run_name']},
                     # Runtime state is not a GitOps output. Native GC follows the intake Agent.
                     'ownerReferences': [{'apiVersion': 'egregon.ai/v1alpha1', 'kind': 'Agent',
                                          'name': owner['metadata']['name'], 'uid': owner['metadata']['uid']}]},
        'data': {'state.json': json.dumps(state, ensure_ascii=False)},
    }
    try:
        request('POST', COLLECTION, cm)
    except urllib.error.HTTPError as error:
        if error.code != 409:
            raise
        _, previous = read_state()
        if previous['task_id'] == state['task_id'] and previous['request'] == state['request'] and previous['results']['intake'] == result:
            return {'status': 'already_accepted', 'step': 'intake'}
        raise InvalidResult('This workflow already has a different input/result')
    receipts = [message(role, state) for role in ['budget', 'requirements']]
    return {'status': 'accepted', 'step': 'intake', 'deliveries': receipts}


def submit(step, task_id, result):
    if step not in ['budget', 'requirements', 'writer']:
        raise InvalidResult('Use start for intake; submit accepts budget, requirements or writer')
    require_actor(step)
    for _ in range(4):
        cm, state = read_state()
        if state['task_id'] != task_id:
            raise InvalidResult('task_id does not belong to this workflow')
        if step in state['results']:
            if state['results'][step] == result:
                return {'status': 'already_accepted', 'step': step}
            raise InvalidResult('A different result has already been accepted for ' + step)
        expected_phase = 'writing' if step == 'writer' else 'reviewing'
        if state['phase'] != expected_phase:
            raise InvalidResult('Step ' + step + ' is not permitted in phase ' + state['phase'])
        validate_result(step, result, state)
        updated = deepcopy(state)
        updated['results'][step] = result
        next_role = None
        if step == 'writer':
            updated['phase'] = 'done'
        elif all(k in updated['results'] for k in ['budget', 'requirements']):
            updated['phase'] = 'writing'
            next_role = 'writer'
        cm['data']['state.json'] = json.dumps(updated, ensure_ascii=False)
        try:
            # resourceVersion from GET is preserved: two simultaneous reviews cannot overwrite one another.
            request('PUT', STATE_PATH, cm)
        except urllib.error.HTTPError as error:
            if error.code == 409:
                continue
            raise
        if next_role:
            receipt = message(next_role, updated)
        elif step == 'writer':
            mcp = updated['queue_mcp']
            receipt = cli(['mcp/' + mcp['namespace'] + '/' + mcp['name'] + '/reply',
                           '--target-uid', mcp['uid'], '--args', json.dumps({
                               'task_id': task_id, 'reply_id': 'workflow-final', 'result': result,
                           }, ensure_ascii=False)])
        else:
            receipt = None
        return {'status': 'accepted', 'step': step, 'phase': updated['phase'], 'delivery': receipt}
    raise RuntimeError('Concurrent state update did not settle; no result was accepted by this call')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    first = commands.add_parser('start')
    first.add_argument('--input', type=Path, required=True)
    first.add_argument('--result', type=Path, required=True)
    later = commands.add_parser('submit')
    later.add_argument('--step', choices=['budget', 'requirements', 'writer'], required=True)
    later.add_argument('--task-id', required=True)
    later.add_argument('--result', type=Path, required=True)
    commands.add_parser('show')
    args = parser.parse_args()
    if args.command == 'show':
        output = read_state()[1]
    elif args.command == 'start':
        output = start(json.loads(args.input.read_text()), json.loads(args.result.read_text()))
    else:
        output = submit(args.step, args.task_id, json.loads(args.result.read_text()))
    print(json.dumps(output, ensure_ascii=False))


if __name__ == '__main__':
    try:
        main()
    except InvalidResult as error:
        print('invalid_result: ' + str(error), file=sys.stderr)
        sys.exit(2)
    except Exception as error:
        print(type(error).__name__ + ': ' + str(error), file=sys.stderr)
        sys.exit(1)
