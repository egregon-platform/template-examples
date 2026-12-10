# Project repository and GitHub connection

The deployment context supplies `repository` (owner/name), `base_branch`, and the HTTP/SSH ProtocolAdapter references in `github`. Work only on the repositories authorised by the assignment; a template source repository is not automatically a development target. Preserve other contributors' work. Do not copy a private key or token into your Sandbox, messages, code or logs.

The GitHub adapters belong to the installation owner. Their upstream credentials remain in their Secrets; they do not give access to the host, physical Kubernetes or another Workspace. Discover the current `status.service.dns_name` and ports of the named ProtocolAdapter through the native Workspace API rather than hardcoding its Service address. The native kubeconfig can be prepared with:

```sh
python3 /opt/egregon-example/native.py kubeconfig
export KUBECONFIG="$EGREGON_RUNTIME_WORKDIR/.kcp/config.json"
```

For the HTTP adapter, use `http://<current status.service.dns_name>` as GITHUB_API_URL. Repository API paths are `/repos/<repository from your context>`. The adapter supplies upstream Authorization: do not add your own token. Use the current GitHub API contract and guard updates with the current file/branch SHA. An interrupted write has an unknown outcome; inspect that specific operation before sending it again.

For SSH, read the public ConfigMap named by `github.ssh.public_configmap` in the adapter's namespace. Verify its `host_key.pub` against its published `fingerprint`, then pin that key for the current Service DNS name in your local known_hosts file. Use `StrictHostKeyChecking=yes` and `BatchMode=yes`; do not trust unchecked ssh-keyscan output. A Git remote is `ssh://git@<current adapter DNS>/<repository>.git`. Set GIT_SSH_COMMAND for every fetch/push, or configure the current repository only. A new adapter lifetime requires a freshly verified public pin.

GitHub permissions follow the adapter's upstream credential, not your Workspace rights. A read-only deploy key cannot push. Report a refusal instead of borrowing another credential or silently switching to an unapproved connection. If an authorised HTTP API adapter can publish the assigned change, use that documented capability and report the resulting revision.
