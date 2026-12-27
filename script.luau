local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Find the lowest room currently in CurrentRooms (starts at 0 in Reception)
local count = math.huge
for _, room in ipairs(workspace.CurrentRooms:GetChildren()) do
	local num = tonumber(room.Name)
	if num and num < count then
		count = num
	end
end
if count == math.huge then count = 0 end

local function getCharacterParts()
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")
	local rootPart = character:WaitForChild("HumanoidRootPart")
	return character, humanoid, rootPart
end

local function getSafeTargetPosition(targetInstance)
	if not targetInstance then return nil end

	-- If a ProximityPrompt is passed, its parent BasePart is guaranteed to be at the exact interaction spot
	if targetInstance:IsA("ProximityPrompt") then
		targetInstance = targetInstance.Parent
	end

	if targetInstance:IsA("BasePart") then
		return targetInstance.Position
	elseif targetInstance:IsA("Model") then
		-- Prefer a prompt's parent part, then physical Door/Hitbox parts, then GetPivot()
		local prompt = targetInstance:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and prompt.Parent and prompt.Parent:IsA("BasePart") then
			return prompt.Parent.Position
		end
		local mainPart = targetInstance:FindFirstChild("Door")
			or targetInstance:FindFirstChild("Hidden")
			or targetInstance:FindFirstChildWhichIsA("BasePart", true)
		if mainPart and mainPart:IsA("BasePart") then
			return mainPart.Position
		end
		return targetInstance:GetPivot().Position
	end
	return nil
end

local function teleportTo(targetInstance)
	local pos = getSafeTargetPosition(targetInstance)
	if not pos then return end

	local _, _, rootPart = getCharacterParts()
	rootPart.AssemblyLinearVelocity = Vector3.zero
	rootPart.CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0))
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
	task.wait(0.3)

	-- When Door 50 opens (spawning Room 52), jump straight to Room 51's door
	if count == 50 then
		workspace.CurrentRooms:WaitForChild("52")
		task.wait(0.2)

		local room51 = workspace.CurrentRooms:WaitForChild("51")
		local door51 = room51:WaitForChild("Door")
		teleportTo(door51)
		task.wait(0.15)

		local door51Prompt = door51:FindFirstChildWhichIsA("ProximityPrompt", true)
		if door51Prompt then
			triggerPrompt(door51Prompt)
		end

		count = 51
		workspace.CurrentRooms:WaitForChild("53")
		continue
	end

	local doorPrompt = door:FindFirstChildWhichIsA("ProximityPrompt", true)

	if doorPrompt then
		local keyModel = room:FindFirstChild("KeyObtain", true)

		-- Search drawers if KeyObtain isn't out in the open (Reception has it on the desk)
		if not keyModel then
			for _, prompt in ipairs(room:GetDescendants()) do
				if prompt:IsA("ProximityPrompt") and prompt.Enabled and not prompt:IsDescendantOf(door) then
					teleportTo(prompt)
					task.wait(0.1)
					triggerPrompt(prompt)
					task.wait(0.25)

					keyModel = room:FindFirstChild("KeyObtain", true)
					if keyModel then break end
				end
			end
		end

		-- Teleport straight to KeyObtain's prompt part, pick it up, and equip it
		if keyModel then
			local keyPrompt = keyModel:FindFirstChildWhichIsA("ProximityPrompt", true)
			teleportTo(keyPrompt or keyModel)
			task.wait(0.15)
			triggerPrompt(keyPrompt)

			repeat
				task.wait(0.1)
			until getKeyTool() ~= nil
		end

		local keyTool = getKeyTool()
		if keyTool then
			local character, humanoid = getCharacterParts()
			if keyTool.Parent ~= character then
				humanoid:EquipTool(keyTool)
				task.wait(0.15)
			end
		end
	end

	-- Teleport to the door's prompt part (or physical Door mesh) and unlock it
	teleportTo(doorPrompt or door)
	task.wait(0.15)
	if doorPrompt and doorPrompt:IsDescendantOf(door) then
		triggerPrompt(doorPrompt)
	end

	count += 1
	workspace.CurrentRooms:WaitForChild(tostring(count + 1))
end
