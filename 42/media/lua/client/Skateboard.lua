local Functions = require"Skateboard/Functions"
local ISSkateboardTimedAction = require"Skateboard/TimeAction"
local ISVehicleMenuOriginal_FillMenuOutsideVehicle = ISVehicleMenu.FillMenuOutsideVehicle
local ISUIHandlerOriginal_onKeyStartPressed = ISUIHandler.onKeyStartPressed
local ISVehicleMenuOriginal_onExit = ISVehicleMenu.onExit
local ISVehicleMenuOriginal_onHornStart = ISVehicleMenu.onHornStart
local ISVehicleMenuOriginal_onShowSeatUI = ISVehicleMenu.onShowSeatUI
local ISVehicleMenuOriginal_onToggleHeater = ISVehicleMenu.onToggleHeater
local ISVehicleMenuOriginal_onShutOff = ISVehicleMenu.onShutOff
local ISInventoryPaneContextMenuOriginal_doPlace3DItemOption = ISInventoryPaneContextMenu.doPlace3DItemOption
local ISInventoryPaneContextMenuOriginal_dropItem = ISInventoryPaneContextMenu.dropItem

ISVehicleMenu.FillMenuOutsideVehicle = function(player, context, vehicle, test)
	if not vehicle:getScriptName() == "Base.Skateboard" then
		ISVehicleMenuOriginal_FillMenuOutsideVehicle(player, context, vehicle, test)
		return
	end

	context:addOption(getText("ContextMenu_Grab_Skateboard"), player, function(player, vehicle)
		ISTimedActionQueue.add(ISPathFindAction:pathToVehicleAdjacent(getSpecificPlayer(player), vehicle))
		ISTimedActionQueue.add(ISSkateboardTimedAction:grab(getSpecificPlayer(player), vehicle, 50))
	end, vehicle)
end

ISUIHandler.onKeyStartPressed = function(key)
	local source = getPlayer()
	if not source then return end
	local vehicle = source:getVehicle() or source:getNearVehicle()
	if vehicle == nil then return end

	if not vehicle:getScriptName() == "Base.Skateboard" and key ~= getCore():getKey("Toggle UI") then
		ISUIHandlerOriginal_onKeyStartPressed(key)
		return
	end

	ISUIHandler.toggleUI()
end

ISVehicleMenu.onExit = function(playerObj, seatFrom)
	local vehicle = playerObj:getVehicle()
	if vehicle:getScriptName() == "Base.Skateboard" then return end

	ISVehicleMenuOriginal_onExit(playerObj, seatFrom)
end

ISVehicleMenu.onHornStart = function(playerObj)
	local vehicle = playerObj:getVehicle()
	if vehicle:getScriptName() == "Base.Skateboard" then return end

	ISVehicleMenuOriginal_onHornStart(playerObj)
end

ISVehicleMenu.onShowSeatUI = function(playerObj, vehicle)
	local vehicle = ISVehicleMenu.getVehicleToInteractWith(playerObj)
	if vehicle:getScriptName() == "Base.Skateboard" then return end

	ISVehicleMenuOriginal_onShowSeatUI(playerObj, vehicle)
end

ISVehicleMenu.onToggleHeater = function(playerObj)
	local vehicle = playerObj:getVehicle()
	if vehicle:getScriptName() == "Base.Skateboard" then return end

	ISVehicleMenuOriginal_onToggleHeater(playerObj)
end

ISVehicleMenu.onShutOff = function(playerObj)
	local vehicle = playerObj:getVehicle()
	if vehicle:getScriptName() == "Base.Skateboard" then return end

	ISVehicleMenuOriginal_onShutOff(playerObj)
end

ISInventoryPaneContextMenu.doPlace3DItemOption = function(items, player, context)
	local localItems = ISInventoryPane.getActualItems(items)

	if localItems[1]:getFullType() ~= "Dislaik.Skateboard" or (localItems[1]:getFullType() == "Dislaik.Skateboard" and localItems[1]:isBroken()) then
		ISInventoryPaneContextMenuOriginal_doPlace3DItemOption(items, player, context)
	end
end

ISInventoryPaneContextMenu.dropItem = function(item, player)
	if item:getFullType() ~= "Dislaik.Skateboard" or item:isBroken() then
		SInventoryPaneContextMenuOriginal_dropItem(item, player)
		return
	end

	local source = getSpecificPlayer(player)

	if source:isHandItem(item) then
		ISTimedActionQueue.add(ISUnequipAction:new(source, item, 50))
	end

	ISInventoryPaneContextMenu.transferIfNeeded(source, item)
	ISTimedActionQueue.add(ISSkateboardTimedAction:drop(source, item, 50))
end

local onKeyPressed = function(key)
	local source = getPlayer()
	if not source then return end

	if key == getCore():getKey("Forward") then
		local vehicle = source:getVehicle()
		if not vehicle then return end
		if vehicle:getScriptName() ~= "Base.Skateboard" then return end
		if not instanceof(source, 'IsoPlayer') then return end
		if not source:isLocalPlayer() then return end
		if not vehicle:isDriver(source) then return end

		source:SetVariable("VehicleForward", "false")

		if isClient() then
			sendClientCommand(source, "Skateboard", "VehicleForward", {
				forward = false
			})
		end

		Functions.endSoundRide(vehicle, "SkateboardRide")
	end
end

local onKeyStartPressed = function(key)
	local source = getPlayer()
	if not source then return end

	if key == getCore():getKey("Interact") then
		local vehicle = source:getVehicle() or source:getNearVehicle()
		if not vehicle then return end
		if vehicle:getScriptName() ~= "Base.Skateboard" then return end

		if Functions.isInsideVehicle(source) then
			local speed = vehicle:getCurrentSpeedKmHour()
			vehicle:exit(source)
			vehicle:setHotwired(false)
			source:SetVariable("VehicleScriptName", "")
			source:SetVariable("VehicleForward", "false")

			if isClient() then
				sendClientCommand(source, "Skateboard", "PlayerExit", {})
			end

			Functions.endSoundRide(vehicle, "SkateboardRide")

			--[[  Speed - Chance of falling
				15 KPH - 20%
				20 KPH - 30%
				25 KPH - 40%
				30 KPH - 50%
				40 KPH = 70%
				50 KPH = 90%
				55+ KPH = 100%
			]]
			
			if speed > 15 then
				local chance = math.max(20, math.min(100, 20 + (speed - 15) * 2))
				if ZombRand(100) > chance then return end

				Functions.bumpVehicle(source, "FallForward", "SkateboardRide")
			end
		else
			local Vdist = math.sqrt(((source:getX() - vehicle:getX()) ^ 2) + ((source:getY() - vehicle:getY()) ^ 2))
			if Vdist > 0.8 then return end
			if vehicle:getDriver() then return end -- Not nil

			source:SetVariable("VehicleScriptName", vehicle:getScriptName())

			if isClient() then
				sendClientCommand(source, "Skateboard", "PlayerEnter", {
					vehicleId = vehicle:getId()
				})
			else
				vehicle:repair()
			end

			vehicle:enter(0, source)
			vehicle:setHotwired(true)
			vehicle:engineDoRunning()
		end
	end

	if key == getCore():getKey("Forward") then
		local vehicle = source:getVehicle()
		if not vehicle then return end
		if vehicle:getScriptName() ~= "Base.Skateboard" then return end
		if not instanceof(source, 'IsoPlayer') then return end
		if not source:isLocalPlayer() then return end
		if not vehicle:isDriver(source) then return end

		source:SetVariable("VehicleForward", "true")

		if isClient() then
			sendClientCommand(source, "Skateboard", "VehicleForward", {
				forward = true
			})
		end

		Functions.startSoundRide(vehicle, "SkateboardRide", 0.1)
	end
end

local everyTenMinutes = function()
	local source = getPlayer()
	if not source then return end
	local vehicle = source:getVehicle()
	if not vehicle then return end
	if vehicle:getScriptName() ~= "Base.Skateboard" then return end
	if vehicle:getCurrentSpeed() == 0 then return end

	local random = ZombRand(100)
	local nimbleLevel = source:getPerkLevel(Perks.Nimble)
	local fallChances = {15, 10, 5}
	local chance = fallChance[nimbleLevel + 1] or 0

	if random < chance then
		Functions.bumpVehicle(source, "Random", "SkateboardRide")
	end

	if nimbleLevel ~= 10 then
		source:getXp():AddXP(Perks.Nimble, 1)
	end
end

local onZombieUpdate = function(zombie)
	local source = getPlayer()
	if not source then return end
	local vehicle = source:getVehicle()
	if not vehicle then return end
	if vehicle:getScriptName() ~= "Base.Skateboard" then return end
	if not vehicle:getDistanceSq(zombie) < 0.6 then return end

	local bodyDamage = source:getBodyDamage()

	if vehicle:getCurrentSpeedKmHour() < 7 then
		if zombie:isCrawling() then return end
		if zombie:isOnFloor() then return end
		if zombie:getVariableBoolean("AttackDidDamage") then return end
		if zombie:getHitReaction() == "ZombieGrab" then return end

		zombie:setHitReaction("ZombieGrab")
		bodyDamage:AddRandomDamageFromZombie(zombie, nil)
		return
	end

	Functions.bumpVehicle(source, "Random", "SkateboardRide")
end

local onTick = function(tick)
    local source = getPlayer()
    if not source then return end
    local vehicle = source:getVehicle()
    if not vehicle then return end
    if vehicle:getScriptName() ~= "Base.Skateboard" then return end

    local vehicleWorldPos = vehicle:getWorldPos(Vector3f.new(0, 0, 0), Vector3f.new(0, 0, 0))
    local gridSquare = getSquare(vehicleWorldPos:x(), vehicleWorldPos:y(), vehicleWorldPos:z())
    local stats = source:getStats()
    local vehicleScriptFile = string.split(string.split(vehicle:getScript():getFileName(), "/")[5], "\\.")[1]
    local vehicleSpeed = vehicle:getCurrentSpeedKmHour()

    if getPlayerVehicleDashboard(source:getPlayerNum()).vehicle ~= nil then
        getPlayerVehicleDashboard(source:getPlayerNum()):setVehicle(nil)
        vehicle:setHotwired(true)
        vehicle:engineDoRunning()

        if not source:containsVariable("VehicleScriptName") then
            source:SetVariable("VehicleScriptName", vehicle:getScriptName())
        end
    end

    if instanceof(gridSquare:getDeadBody(), "IsoDeadBody") then
        if vehicleSpeed > 10 then
            -- 60% chance to fall
            if ZombRand(100) < 60 then
                Functions.bumpVehicle(source, "FallForward", "SkateboardRide")
            end
        end
    end

    if vehicle:isDoingOffroad() then
        local nimbleLevel = source:getPerkLevel(Perks.Nimble)

        if vehicleSpeed > 10 and nimbleLevel >= 0 and nimbleLevel <= 2 then
            local fallChance = {95, 90, 85}

            if ZombRand(100) < fallChance[nimbleLevel + 1] then
                Functions.bumpVehicle(source, "FallForward", "SkateboardRide")
            end
        end
    end

    if vehicleSpeed < -15 then
        local nimbleLevel = source:getPerkLevel(Perks.Nimble)

        if vehicleSpeed < -15 and nimbleLevel >= 0 and nimbleLevel <= 2 then
            local fallChance = {95, 80, 60}

            if ZombRand(100) < fallChance[nimbleLevel + 1] then
                Functions.bumpVehicle(source, "FallBackward", "SkateboardRide")
            end
        end
    end

    if vehicleSpeed == 0 then
        Functions.endSoundRide(vehicle, "SkateboardRide")
    end

    if vehicleSpeed ~= 0 then
        if stats:getEndurance() > 0.05 then
            stats:setEndurance(stats:getEndurance() - 0.0001)

            if stats:getEndurance() > 0.27 then
                if vehicleScriptFile == "Vehicle_SkateboardSlow" then
                    vehicle:setScript("Base.Skateboard")
                end
            else
                if vehicleScriptFile == "Vehicle_Skateboard" then
                    vehicle:setScript("Base.Skateboard_Slow")
                    vehicle:setScriptName("Base.Skateboard")
                end
            end
        end
    end

    if vehicle:isRegulator() then
        vehicle:setRegulator(false)
        vehicle:setRegulatorSpeed(0)
    end

    if source:containsVariable("VehicleForward") then
        if source:getVariableBoolean("VehicleForward") and not vehicle:getEmitter():isPlaying("SkateboardRide") then
            Functions.startSoundRide(vehicle, "SkateboardRide", 0.1)
        end
    end

    if not isClient() and Functions.isCollides(vehicle) then
        Functions.bumpVehicle(source, "FallForward", "SkateboardRide")
    end
end

Events.OnKeyStartPressed.Add(onKeyStartPressed)
Events.OnKeyPressed.Add(onKeyPressed)
Events.EveryTenMinutes.Add(everyTenMinutes)
Events.OnZombieUpdate.Add(onZombieUpdate)
Events.OnTick.Add(onTick)