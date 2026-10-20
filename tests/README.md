# Economy and capture prototype tests

These tests cover the approved Power-per-second income rules, IncomeService, production DataInit wiring and the income visual's independence from legacy cooldown. They do not use ProfileStore, Emitter2D, real player profiles, real remote traffic or any DataStore. No test framework package is installed.

## Studio layout

Use MCP to install the following temporary test tree, reusing names rather than creating duplicates:

```text
ServerStorage.UnitTest
  RunUnitTest                 <- tests/RunUnitTest.luau
  Cases
    IncomeCalculator_Test     <- tests/Cases/IncomeCalculator_Test.luau
    IncomeService_Test        <- tests/Cases/IncomeService_Test.luau
    EmployeeIncomeVisual_Test <- tests/Cases/EmployeeIncomeVisual_Test.luau
    CaptureRules_Test         <- tests/Cases/CaptureRules_Test.luau
    CaptureService_Test       <- tests/Cases/CaptureService_Test.luau
    CaptureScene_Test         <- tests/Cases/CaptureScene_Test.luau
  Support
    IncomeFixture             <- tests/Support/IncomeFixture.luau
    CaptureFixture            <- tests/Support/CaptureFixture.luau
  Sources
    IncomeCalculator          <- current production module copy
    IncomeService             <- current production module copy
    DataInitUnderTest         <- test-only module wrapper around current DataInit
    EmployeeVisualUnderTest   <- test-only module wrapper around current EmployeeVisualController
    CaptureRules              <- production module copy
    CaptureService            <- production module copy
    CaptureSessionData        <- production module copy
    CaptureBootstrapUnderTest <- optional production bootstrap wrapper for native Play integration
  Assets
    EmployeeMoneyBar          <- clone of ReplicatedStorage.Assets.UI.EmployeeMoneyBar
  IncomeBootstrapIntegration  <- tests/IncomeBootstrapIntegration.luau
ServerScriptService.UnitTestRunner (Disabled = true)
```

Before Play, snapshot the Disabled state of gameplay Scripts/LocalScripts, disable them temporarily, and confirm UnitTestRunner is disabled. This prevents the real session/bootstrap scripts from opening either the Studio Test or Live DataStore. Do not change ModuleScript source for ProfileStore or Emitter2D. Keep the test tree out of the published place.

Start Play, then invoke on the **Server** DataModel:

```luau
local tests = game:GetService("ServerStorage").UnitTest
local unit = require(tests.RunUnitTest)(nil, 5)
local integration = require(tests.IncomeBootstrapIntegration)()
return { Unit = unit, Bootstrap = integration }
```

Read Output for `[PASS]`, `[FAIL]`, and `[SUMMARY]`. A passing run has no failed or timed-out cases. Signals and clock in unit cases are deterministic fakes; only test-runner timeout bookkeeping uses real time.

`DataInitUnderTest` is generated in Edit mode from the actual production script body, with exactly this wrapper. Do not edit or reimplement the body in the fixture:

```luau
return function(environment)
    local game = environment.game
    local require = environment.require
    local Instance = environment.Instance
    local task = environment.task
    local os = environment.os
    -- Insert current production DataInit.Source verbatim here.
end
```

The wrapper lets the engine compile and execute the real bootstrap during Play against fakes; it does not enable `LoadStringEnabled`. Leave the Emitter2D vendor script and modules unchanged, including their Disabled state; they do not open player profiles.

Generate EmployeeVisualUnderTest the same way, with only `local game = environment.game` and `local task = environment.task` before the unchanged controller body. Do not add a second return statement after its body. Visual tests use a cloned real GUI template and real model ancestry, with fake services and captured background jobs. They check construction, fixed presentation interval and cleanup; they do not render or run particles/tweens.

Stop Play. Restore every captured Disabled state and remove the temporary test tree/manual runner created for this run. Verify local/Studio sources match, protected libraries are unchanged, and no fixture or gameplay-disable state remains.

## What the checks establish

- Approved money rules: Power is money/second, setup only gates placement; cooldown and setup bonuses are ignored. Offline retains the eight-hour cap and aggregate rounding.
- Invalid Power and records are skipped; future timestamps cannot grant negative money.
- Require/Init do no gameplay work; Start is idempotent; one/two/four fake players earn independently.
- Notifications settle complete one-second intervals, carrying partial elapsed time forward; long frames produce one aggregated settlement. There is no half-second payment. Fractional cash carries between settlements for each player/employee.
- Employee changes, slot removal, player departure and Stop/restart clean fractional state.
- Visual payload names/shape are preserved at the injected boundary. The unchanged DataManager remains responsible for UpdateMoneyPad.
- Integration executes the actual DataInit source against fake services/sessions and verifies startup, per-player earnings and shutdown.
- The income money bar no longer waits for or uses the legacy Cooldown attribute; presentation cadence is fixed and independent of money computation.
- IncomeService.Create() has independent state and cleanup; the default API still supports DataInit.
- Capture rules/service cover claims, deadlines, directional crossing, cancellation, placement and speed purchase with fake players, signals, clock and session data.
- CaptureScene_Test reads the authored Studio objects before starting the prototype, checking boundary distance, references, events, GUI and Tool handles. Install the scene snapshot/bindings from studio/README.md first.

The final combined run has 80 unit/definition cases plus 3 bootstrap cases. The optional CaptureBootstrapUnderTest wrapper injects `game`, `script`, and `require` before the unchanged bootstrap body; it permits observing the session repository during real-object Play integration while legacy save bootstraps stay disabled. That native integration is recorded in docs/refactor/phase-2-verification.md and is separate from the fake service tests. Do not start the real legacy DataInit during these tests.

This is not a full-game playthrough, a rendering benchmark or an actual multi-client network test. Those should be run separately with isolated save data when later subsystems are refactored.
