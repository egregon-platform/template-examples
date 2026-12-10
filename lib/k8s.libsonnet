// Bootstrap subset of ai-platform/infra/argo/libs/k8s.libsonnet.
{
  cluster_role(name, rules, labels=null, wave=null):: {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'ClusterRole',
    metadata: {
      name: name,
      [if labels != null then 'labels']: labels,
      [if wave != null then 'annotations']: {
        'argocd.argoproj.io/sync-wave': std.toString(wave),
      },
    },
    rules: rules,
  },

  role(name, rules, namespace=null, wave=null):: {
    kind: 'Role',
    apiVersion: 'rbac.authorization.k8s.io/v1',
    metadata: {
      name: name,
      [if namespace != null then 'namespace']: namespace,
      [if wave != null then 'annotations']: {
        'argocd.argoproj.io/sync-wave': std.toString(wave),
      },
    },
    rules: rules,
  },

  roleBinding(name, role, sa, namespace=null, wave=null):: {
    kind: 'RoleBinding',
    apiVersion: 'rbac.authorization.k8s.io/v1',
    metadata: {
      name: name,
      [if namespace != null then 'namespace']: namespace,
      [if wave != null then 'annotations']: {
        'argocd.argoproj.io/sync-wave': std.toString(wave),
      },
    },
    roleRef: {
      kind: 'Role',
      name: role,
      apiGroup: 'rbac.authorization.k8s.io',
    },
    subjects: [
      {
        kind: 'ServiceAccount',
        name: sa,
      },
    ],
  },

  clusterRoleBinding(name, role, sa, namespace, wave=null):: {
    apiVersion: 'rbac.authorization.k8s.io/v1',
    kind: 'ClusterRoleBinding',
    metadata: {
      name: name,
      [if wave != null then 'annotations']: {
        'argocd.argoproj.io/sync-wave': std.toString(wave),
      },
    },
    roleRef: {
      apiGroup: 'rbac.authorization.k8s.io',
      kind: 'ClusterRole',
      name: role,
    },
    subjects: [
      {
        kind: 'ServiceAccount',
        name: sa,
        namespace: namespace,
      },
    ],
  },


  configMap(name, data, namespace=null, annotations={}):: {
    apiVersion: 'v1',
    kind: 'ConfigMap',
    metadata: { name: name, [if namespace != null then 'namespace']: namespace, annotations: annotations },
    data: data,
  },
  clusterRoleBindingGroup(name, role, group, wave=null):: self.clusterRoleBinding(name, role, null, null, wave) {
    subjects: [{ apiGroup: 'rbac.authorization.k8s.io', kind: 'Group', name: group }],
  },
}
