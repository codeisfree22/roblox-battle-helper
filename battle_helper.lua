local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local Config = {
	-- Power thresholds
	PowerTarget = 60000,
	PowerSaveThreshold = 25000,
	PowerCheckInterval = 1.0,

	-- Speed & loop pacing
	AutoSpeed = true,
	BattleSpeed = 10,          -- Clamped 1..10
	LowGraphics = true,
	HideCutscenes = true,
	MuteSounds = true,

	-- Combat / farm toggles
	AutoBattle = false,
	TargetBy = "BossFirst",    -- "BossFirst" | "LowestHP" | "HighestHP"
}

local function clampSpeed(value)
	return math.clamp(math.floor(value), 1, 10)
end

local function applyPerformanceSettings()
	if Config.MuteSounds then
		local soundService = game:GetService("SoundService")
		pcall(function()
			soundService.RespectFilteringEnabled = true
			for _, desc in ipairs(workspace:GetDescendants()) do
				if desc:IsA("Sound") then
					desc.Volume = 0
				end
			end
		end)
	end

	if Config.LowGraphics then
		local lighting = game:GetService("Lighting")
		pcall(function()
			lighting.GlobalShadows = false
			lighting.EnvironmentSpecularScale = 0
			lighting.EnvironmentDiffuseScale = 0
		end)
	end
end

local function getCurrentPower()
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local power = leaderstats:FindFirstChild("Power")
		if power and (power:IsA("NumberValue") or power:IsA("IntValue")) then
			return power.Value
		end
	end

	local attr = player:GetAttribute("Power")
	if typeof(attr) == "number" then
		return attr
	end

	return 0
end

local function chooseTarget(enemies)
	local best = nil
	local bestScore = (Config.TargetBy == "LowestHP") and math.huge or -math.huge

	for _, enemy in ipairs(enemies) do
		local hum = enemy:FindFirstChildOfClass("Humanoid")
		local root = enemy:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			if Config.TargetBy == "BossFirst" and enemy:GetAttribute("IsBoss") == true then
				return enemy
			elseif Config.TargetBy == "LowestHP" then
				if hum.Health < bestScore then
					bestScore = hum.Health
					best = enemy
				end
			elseif Config.TargetBy == "HighestHP" then
				if hum.Health > bestScore then
					bestScore = hum.Health
					best = enemy
				end
			end
		end
	end

	return best
end

local function stepBattle(dt)
	if not Config.AutoBattle then
		return
	end

	local speedMultiplier = Config.AutoSpeed and clampSpeed(Config.BattleSpeed) or 1
	local effectiveDt = dt * speedMultiplier

	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if not enemiesFolder then
		return
	end

	local enemies = {}
	for _, child in ipairs(enemiesFolder:GetChildren()) do
		if child:IsA("Model") then
			table.insert(enemies, child)
		end
	end

	local target = chooseTarget(enemies)
	if target then
		player:SetAttribute("CurrentTarget", target.Name)
		player:SetAttribute("EffectiveStepDt", effectiveDt)
	end
end

applyPerformanceSettings()

task.spawn(function()
	while player.Parent do
		local power = getCurrentPower()
		player:SetAttribute("PowerMetTarget", power >= Config.PowerTarget)
		player:SetAttribute("PowerInSaveZone", power >= Config.PowerSaveThreshold)
		task.wait(Config.PowerCheckInterval)
	end
end)

RunService.Heartbeat:Connect(stepBattle)
