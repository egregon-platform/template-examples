#!/usr/bin/env python3
"""Give this ExternalClient access to this Queue, using their actual live identities.
Run as the installation operator with kubectl configured for the intended Workspace.
No key or other credential is read by this script.
"""
import argparse
import json
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--namespace', required=True)
    args = parser.parse_args()
    kube = ['kubectl', '-n', args.namespace]
    client = json.loads(subprocess.check_output(kube + ['get', 'externalclient', 'workflow-client', '-o', 'json']))
    queue = json.loads(subprocess.check_output(kube + ['get', 'queue', 'requests', '-o', 'json']))
    subject = client['status']['subject']
    mcp = queue['status']['mcp']
    owner = {'apiVersion': client['apiVersion'], 'kind': 'ExternalClient', 'name': client['metadata']['name'], 'uid': client['metadata']['uid']}
    metadata = {'name': 'workflow-client-access', 'namespace': args.namespace, 'ownerReferences': [owner]}
    role = {'apiVersion': 'rbac.authorization.k8s.io/v1', 'kind': 'Role', 'metadata': metadata, 'rules': [
        {'apiGroups': ['egregon.ai'], 'resources': ['externalclients'], 'resourceNames': ['workflow-client'], 'verbs': ['get', 'receive', 'ack']},
        {'apiGroups': ['egregon.ai'], 'resources': ['queues'], 'resourceNames': ['requests'], 'verbs': ['get', 'enqueue', 'get_task', 'subscribe', 'cancel_task']},
        {'apiGroups': ['egregon.ai'], 'resources': ['mcps'], 'resourceNames': [mcp['name']], 'verbs': ['get', 'enqueue', 'get_task', 'subscribe', 'cancel_task']},
    ]}
    binding = {'apiVersion': 'rbac.authorization.k8s.io/v1', 'kind': 'RoleBinding', 'metadata': metadata,
               'roleRef': {'apiGroup': 'rbac.authorization.k8s.io', 'kind': 'Role', 'name': metadata['name']},
               'subjects': [{'apiGroup': 'rbac.authorization.k8s.io', 'kind': 'User', 'name': subject['name']}]}
    namespace = json.loads(subprocess.check_output(['kubectl', 'get', 'namespace', args.namespace, '-o', 'json']))
    # Workspace entry is separate from the namespaced Queue/client permissions.
    # The setup already owns the entry ClusterRole. This binding follows the Namespace lifetime,
    # since a cluster-scoped object cannot be owned by a namespaced ExternalClient.
    entry = {'apiVersion': 'rbac.authorization.k8s.io/v1', 'kind': 'ClusterRoleBinding',
             'metadata': {'name': args.namespace + '-workflow-client-entry',
                          'ownerReferences': [{'apiVersion': 'v1', 'kind': 'Namespace', 'name': args.namespace, 'uid': namespace['metadata']['uid']}]},
             'roleRef': {'apiGroup': 'rbac.authorization.k8s.io', 'kind': 'ClusterRole', 'name': args.namespace + '-entry'},
             'subjects': binding['subjects']}
    subprocess.run(kube + ['apply', '-f', '-'], input=json.dumps({'apiVersion': 'v1', 'kind': 'List', 'items': [role, binding, entry]}).encode(), check=True)
    print(json.dumps({'queue_mcp': mcp, 'external_client': client['metadata']['name'], 'subject': subject['name']}))


if __name__ == '__main__':
    main()
