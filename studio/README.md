# Capture prototype — editor-owned definitions

The current Studio already contains these objects. They were authored in Edit mode; gameplay scripts do not build them at runtime. Edit them in Explorer/Properties.

| Path | What to edit |
| --- | --- |
| Workspace.EmployeeCapture.BoundaryLine | Long boundary; X = -105.44, length Z = 285; 100 studs ahead of the house door plane X ≈ -5.44 |
| Workspace.EmployeeCapture.HomeZone | Visible in Explorer, transparent/noncolliding in play; marks the home side. Boundary crossing is checked by the server, not a Touched event |
| Workspace.EmployeeCapture.SpawnPoints | Reset positions for the three authored employees; edit the model pivot as well to change its initial authored position |
| Workspace.EmployeeCapture.Employees | Employee model, Power, DisplayName, State, Deadline, Carrier, SpawnPoint and head CaptureTimer GUI |
| Workspace.EmployeeCapture.Stations | Three placement stations; BaseReference must point at the associated existing house; SlotNumber is a positive number; WorkerDisplay already exists |
| Workspace.EmployeeCapture.SpeedShop | Existing Part, ProximityPrompt and BillboardGui for one session speed purchase |
| ReplicatedStorage.CapturePrototype.Settings | Enabled, duration, range, capacity, prices, speeds, request interval and knockback values; change Enabled before Play to enable/disable the prototype |
| ReplicatedStorage.CapturePrototype.Messages | All notification wording as editable StringValues |
| ReplicatedStorage.CapturePrototype.Events | Four authored RemoteEvents; no runtime event creation |
| ReplicatedStorage.CapturePrototype.Registry | ObjectValues linking the three employees; no runtime tag creation |
| StarterPack.CaptureNet | Net model, Handle, welds and Grip |
| StarterPack.CarriedEmployee | Tool Handle, EmployeeWeld and CurrentEmployee ObjectValue; held outside Backpack until a capture starts |
| StarterGui.CapturePrototypeHUD | Panel layout, text, fonts, colors and format StringValues; cash/inventory are explicitly session-only |

Each editable mesh/body part in a WorkerDisplay has an authored DisplayTransparency attribute so runtime code can show/hide it without creating new definitions. Runtime State/Carrier/Deadline and Tool parenting change during play; defaults exist before Play. The carried NPC remains owned by Workspace and is welded to the existing Tool, so character destruction cannot delete it.

When changing price or speed in Settings, also edit the authored ProximityPrompt/Billboard wording and Messages.SpeedBought. Notification formats and definitions belong to the editor, not runtime string builders.

## Scene snapshot

CapturePrototype.rbxm is an engine-generated binary snapshot, 32,788 bytes, containing five roots:

1. EmployeeCapture → Workspace.
2. CapturePrototype → ReplicatedStorage.
3. CaptureNet → StarterPack.
4. CarriedEmployee → StarterPack.
5. CapturePrototypeHUD → StarterGui.

It contains no runtime authoring/builder script. Load the model file through Studio, move its five roots into the services above, and avoid creating duplicates in an existing scene. Source scripts remain separately versioned under src/. The snapshot was serialized and deserialized with Studio SerializationService; internal employee registry/weld references survive the round trip.

**External bindings:** the existing houses are outside this snapshot. After importing into another checkout/place, manually reassign these ObjectValue.Value properties in Properties:

| ObjectValue | Existing house pivot, approximately |
| --- | --- |
| Workspace.EmployeeCapture.Stations.HomeStation1.BaseReference | (20.20, 8.46, 86.22) |
| Workspace.EmployeeCapture.Stations.HomeStation2.BaseReference | (20.20, 8.46, 18.49) |
| Workspace.EmployeeCapture.Stations.HomeStation3.BaseReference | (20.20, 8.46, -55.29) |

Use the house physically containing that station when positions differ. All three external references deserialize as nil; the current open Studio already has the correct bindings. Existing Base ownership still determines which player may place at a station. This phase does not change the old Base assignment/bootstrap.

## Playing the prototype

Equip CaptureNet. Approach one of the three labelled employee models beyond the line and activate the Tool; mouse targeting is supported, with nearest-in-range fallback for touch/gamepad. Carry the employee across the line toward the houses before its timer ends. This adds one employee to the **prototype session inventory**. Use the placement prompt in your assigned house, then the speed prompt when you have $100 prototype cash. Leaving Play resets prototype progress; it is not the production inventory, money pad or save data.

The prototype's income uses a separate IncomeService.Create() instance with the same calculator, while the existing production income/default API remains intact. No ProfileStore dependency is loaded by the prototype. Emitter2D and ProfileStore sources are unchanged.
