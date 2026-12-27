local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Start from the lowest existing room in CurrentRooms (works even if started mid-run)
local count = 0
for _, room in ipairs(workspace.CurrentRooms:GetChildren()) do
	local num = tonumber(room.Name)
	if num and (count == 0 or num < count) then
		count = num
	end
end

local function getCharacterParts()
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")
	local rootPart = character:WaitForChild("HumanoidRootPart")
	return character, humanoid, rootPart
end

local function teleportTo(targetInstance)
	if not targetInstance then return end
	local _, _, rootPart = getCharacterParts()
	local targetCFrame = targetInstance:IsA("Model") and targetInstance:GetPivot() or targetInstance.CFrame
	
	rootPart.AssemblyLinearVelocity = Vector3.zero
	rootPart.CFrame = CFrame.new(targetCFrame.Position + Vector3.new(0, 2, 0))
end

local function triggerPrompt(prompt)
	if prompt and typeof(fireproximityprompt) == "function" then
		fireproximityprompt(prompt)
	end
end

local function getKeyTool()
	local character = player.Character
	local backpack = player:FindFirstChild("Backpack")

	if character then
		local tool = character:FindFirstChildWhichIsA("Tool")
		if tool then return tool end
	end

	if backpack then
		local tool = backpack:FindFirstChildWhichIsA("Tool")
		if tool then return tool end
	end

	return nil
end

while true do
	local room = workspace.CurrentRooms:WaitForChild(tostring(count))
	local door = room:WaitForChild("Door")
	task.wait(0.25)

	-- At Door 50 (Library), Room 51 is already pre-generated behind it:
	-- jump straight to Room 51's door so the Library despawns behind you
	if count == 50 then
		local room51 = workspace.CurrentRooms:WaitForChild("51")
		local door51 = room51:WaitForChild("Door")
		teleportTo(door51)
		task.wait(0.2)

		local door51Prompt = door51:FindFirstChildWhichIsA("ProximityPrompt", true)
		if door51Prompt then
			triggerPrompt(door51Prompt)
		end

		count = 51
		-- Wait until Room 53 spawns (which means Door 51 opened)
		workspace.CurrentRooms:WaitForChild("53")
		continue
	end

	local doorPrompt = door:FindFirstChildWhichIsA("ProximityPrompt", true)

	if doorPrompt then
		local keyModel = room:FindFirstChild("KeyObtain", true)

		-- Search drawers if KeyObtain isn't visible yet
		if not keyModel then
			for _, prompt in ipairs(room:GetDescendants()) do
				if prompt:IsA("ProximityPrompt") and prompt.Enabled and not prompt:IsDescendantOf(door) then
					local target = prompt:FindFirstAncestorWhichIsA("BasePart") or prompt:FindFirstAncestorOfClass("Model")
					teleportTo(target)
					task.wait(0.1)
					triggerPrompt(prompt)
					task.wait(0.25)

					keyModel = room:FindFirstChild("KeyObtain", true)
					if keyModel then break end
				end
			end
		end

		-- Teleport to KeyObtain and wait until the Tool appears
		if keyModel then
			teleportTo(keyModel)
			task.wait(0.15)
			local keyPrompt = keyModel:FindFirstChildWhichIsA("ProximityPrompt", true)
			triggerPrompt(keyPrompt)

			repeat
				task.wait(0.1)
			until getKeyTool() ~= nil
		end

		-- Equip the key tool
		local keyTool = getKeyTool()
		if keyTool then
			local character, humanoid = getCharacterParts()
			if keyTool.Parent ~= character then
				humanoid:EquipTool(keyTool)
				task.wait(0.15)
			end
		end
	end

	-- Teleport to the current door and open it
	teleportTo(door)
	task.wait(0.15)
	if doorPrompt and doorPrompt:IsDescendantOf(door) then
		triggerPrompt(doorPrompt)
	end

	-- Because DOORS pre-generates 2 rooms ahead, opening door `count` spawns `count + 2`!
	count += 1
	workspace.CurrentRooms:WaitForChild(tostring(count + 1))
end
