// Namespace bootstrap, applied by the installation operator before using memory.
// This shared lazy host is not an output of the setup Run: with no members it is
// intentionally Suspended and must not block that Run's sync-wave health barrier.
local egregon = import '../../lib/egregon.libsonnet';
local config = std.parseJson(std.extVar('config'));
function(namespace_uid)
  egregon.sandbox('memory-workers',
                  config.namespace,
                  config.sandbox_image,
                  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '2', memory: '2Gi' } }) {
    // The Namespace, unlike temporary worker Agents, lasts for the whole installation.
    metadata+: { ownerReferences: [{ apiVersion: 'v1', kind: 'Namespace', name: config.namespace, uid: namespace_uid }] },
    spec+: {
      volumes: [{ name: 'native-api', configMap: { name: 'example-runtime' } }],
      volume_mounts: [{ name: 'native-api', mountPath: '/opt/egregon-example', readOnly: true }],
    },
  }
