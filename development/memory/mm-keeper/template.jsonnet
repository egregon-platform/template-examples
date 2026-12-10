// Register in the customer kcp Workspace as the ClusterTemplate `mm-keeper`, which MemoryPolicy.mental_models.agent_template of every
// bank refers to. The Memory-controller supplies the TLA `memory` (the identity of the work, with `personal_resource` for a personal model). The policy
// of the ordinary family supplies the TLA `projection` in agent_template.parameters: the MemoryProjection {namespace, name} through which the keeper
// reads its model (egregon.mmKeeperTemplate of ../libs/egregon.libsonnet writes it); the personal family passes none. See ../memory-worker/template.libsonnet
// for the arguments.
local template = import '../memory-worker/template.libsonnet';

template('development/memory/mm-keeper', ['memory', 'projection'], optional_tlas=['projection'])
