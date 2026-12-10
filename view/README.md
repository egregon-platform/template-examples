# View: a release board

This standalone View reads one ConfigMap and draws a semantic release process. It demonstrates projected inputs, stable visual IDs, a real resource reference, links, detail levels, an info panel, a progress bar and local state filters. It makes no telemetry query and requires no model.

Choose an existing namespace in the config. Create the sample **input** separately:

```sh
jsonnet --ext-str-file project=view.local.json --ext-str workspace=<your-Workspace> view/data.jsonnet > board.local.json
kubectl apply -f board.local.json
```

Register with `example=view` and invoke the source through its MCP. The setup Run owns only the View. The ConfigMap is intentionally not a self-healed output of that Run: editing process state must not make GitOps reset it to the seed.

`main.jsonnet` declares the View; `view.jsonnet` is its program, executed from the exact revision the parent Run installed. The embedded `egregon.ai/view/v1.libsonnet` library owns the scene helpers. The program reads only the configured `board.json` field from one named ConfigMap, never Secrets or other namespaces.

## Try a state change

Open the View in the graph window, change a step in ConfigMap `release-board` from `active` to `done`, and observe the next refresh. Visual IDs remain stable; the progress and tone change. The tree/regions switch, filter and card expansion are local display operations, not a new workflow transition.

For a headless check, read `status.mcp`, call that exact child's `force_render`, then `get_render`. Check the saved scene, source revision, `scene_sequence` and `error`; `accepted` only schedules a render. An invalid state name makes this small example's program fail explicitly rather than invent a state; the platform keeps the previous good scene with the error.

Installing a View grants no audience access. Grant `get` on the exact View to intended viewers; child-MCP tool access is a separate native grant. The scene is shared, not filtered per viewer, so use only appropriate data.

Delete the View Run through the Run MCP. Remove the separately created sample ConfigMap yourself only if it is still your disposable example data; do not delete a real process's input when retiring a visualization.
