# Project workflow

- Follow the approved per-feature plan, test affected behavior, and commit/push on the active approved branch. Do not amend published commits or merge main without authorization.
- Emitter2D and ProfileStore are vendor libraries: preserve their source and authoring state.
- Author objects in Roblox Studio Edit mode so they are visible and editable in Explorer/Properties: UI, notification text, remotes/bindables, Tools, parts/zones, constraints, attributes, tags and configuration defaults. Do not generate their definitions inside runtime game scripts.
- Runtime code may read authored definitions, update existing properties/ValueObjects/attributes, connect existing events, and reparent existing objects. Never silently create a missing definition at runtime; report the missing authored path.
- When dynamic spawning is explicitly required, use an editor-authored template with all children/attributes/tags already present, and document ownership/cleanup. Prefer pre-authored instances for the current small prototype.
- Keep an editable scene snapshot/manifest and authoring map in Git alongside source; exclude temporary test fixtures. Document any serialization limits. A snapshot is not a runtime builder.
- Use Init/Start/Stop for owners of runtime resources; pure modules do not need empty lifecycle functions. Keep module boundaries small and direct.
