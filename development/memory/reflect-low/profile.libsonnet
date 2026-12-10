local egregon = import '../../../lib/egregon.libsonnet';

// ClusterTemplate sources allow the same profile to serve a bank in another namespace.
function(name, namespace, wave=null)
  egregon.reflectProfile(name, namespace, reflect={ queue: import 'queue.libsonnet' }, wave=wave)
