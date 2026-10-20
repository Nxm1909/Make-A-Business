return function(t)
	local e = t.expect
	local root = workspace.EmployeeCapture
	local definitions = game.ReplicatedStorage.CapturePrototype
	t.test("authored boundary is 100 studs ahead of the door plane", function()
		e.near(root.BoundaryLine.Position.X, -105.44, 0.01)
		e.near(-5.44 - root.BoundaryLine.Position.X, 100, 0.01)
		e.equal(root.BoundaryLine.Size.Z, 285)
		e.falsy(root.BoundaryLine.CanCollide)
		e.falsy(root.HomeZone.CanCollide)
	end)
	t.test("events settings and notifications exist before gameplay", function()
		for _, name in { "CaptureRequest", "StateChanged", "IncomePaid", "SyncRequest" } do
			e.truthy(definitions.Events[name]:IsA("RemoteEvent"))
		end
		for _, name in { "Ready", "Caught", "Delivered", "Escaped", "WrongHome", "SpeedBought", "NotEnoughCash" } do
			e.truthy(definitions.Messages[name]:IsA("StringValue"))
		end
		e.equal(definitions.Settings.CaptureDuration.Value, 12)
		e.equal(definitions.Settings.KnockbackAuthorityTime.Value, 0.4)
	end)
	t.test("employee registry and timer definitions are authored", function()
		e.equal(#definitions.Registry:GetChildren(), 3)
		for _, reference in definitions.Registry:GetChildren() do
			local employee = reference.Value
			e.equal(employee.Parent, root.Employees)
			e.truthy(employee.Head.CaptureTimer.ProgressBg.Fill:IsA("Frame"))
			e.equal(employee.State.Value, "Free"); e.equal(employee.Carrier.Value, nil)
			e.truthy(employee.SpawnPoint.Value:IsA("BasePart"))
		end
	end)
	t.test("station owner references and numeric slots are authored", function()
		e.equal(#root.Stations:GetChildren(), 3)
		for _, station in root.Stations:GetChildren() do
			e.truthy(station.BaseReference.Value:IsA("Model"))
			e.truthy(station.SlotNumber.Value > 0)
			e.falsy(station.Occupied.Value)
			e.truthy(station.Pad.PlaceEmployee:IsA("ProximityPrompt"))
		end
	end)
	t.test("HUD and functional Tool handles exist in authoring services", function()
		e.truthy(game.StarterGui.CapturePrototypeHUD.Panel.Timer:IsA("TextLabel"))
		local net, carry = game.StarterPack.CaptureNet, game.StarterPack.CarriedEmployee
		e.truthy(net.Handle:IsA("BasePart")); e.truthy(carry.Handle:IsA("BasePart"))
		e.falsy(net.Handle.Anchored); e.falsy(carry.Handle.Anchored)
		e.equal(carry.Handle.EmployeeWeld.Part0, carry.Handle)
		e.falsy(carry.Handle.EmployeeWeld.Enabled)
		e.equal(carry.CurrentEmployee.Value, nil)
	end)
end
