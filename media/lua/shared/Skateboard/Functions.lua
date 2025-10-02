local self = {};

self.isInsideVehicle = function(source)
    local vehicle = source:getVehicle()

    return vehicle and true or false
end

self.bump = function(source, dumbType)
    local type = nil;

    source:setBumpFallType("");

    if dumbType == "Random" then
        local random = ZombRand(2);
        dumbType = random == 0 and "FallBackwards" or "FallForward"
    end

    if dumbType == "FallBackwards" then
        type = "stagger";
        source:setBumpFallType("pushedFront");
    elseif dumbType == "FallForward" then
        local random = ZombRand(2);
        type = random == 0 and "left" or "right"
    end

    source:setBumpType(type);
	source:setBumpDone(false);
    source:setBumpFall(true);
	source:reportEvent("wasBumped");
end

self.startSoundRide = function(vehicle, soundName, volume)
    if vehicle:getCurrentSpeedKmHour() > 3 then
        local sound = vehicle:getEmitter():playSoundImpl(soundName, IsoObject.new());
    
        vehicle:getEmitter():setVolume(sound, volume);
    end
end

self.endSoundRide = function(vehicle, soundName)
    if vehicle:getEmitter():isPlaying(soundName) then
        vehicle:getEmitter():stopSoundByName(soundName);
    end
end

self.currentFrontEndDurability = function(vehicle)
    local field = getClassField(vehicle, 62)

    return getClassFieldVal(vehicle, field)
end

self.bumpVehicle = function(source, dumbType, soundName)
    local vehicle = source:getVehicle();

    vehicle:exit(source);
    vehicle:setHotwired(false);
    vehicle:repair()

    self.endSoundRide(vehicle, soundName)

    source:SetVariable("VehicleScriptName", "")
    source:SetVariable("VehicleForward", "false")
    self.bump(source, dumbType)
end

self.isCollides = function(vehicle)
    local currentDurability = vehicle:getPartById("Engine"):getCondition()
    return currentDurability ~= 100
end

return self