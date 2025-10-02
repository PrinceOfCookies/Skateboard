if not isServer() then return end -- Prevent load the file on SP
local Functions = require "Skateboard/Functions"

local onTick = function(tick)
    local players = getOnlinePlayers();

    for i = 0, players:size() - 1 do
        local player = players:get(i);
        if not player then return end

        local vehicle = player:getVehicle();

        if not vehicle or vehicle:getScriptName() ~= "Base.Skateboard" then return end

        local frontDurability = Functions.currentFrontEndDurability(vehicle)
        local curFrontDurability = vehicle:getModDatA().currentFrontEndDurability

        if curFrontDurability == frontDurability then return end

        curFrontDurability = frontDurability

        sendServerCommand(player, "Skateboard", "BumpVehicle", {
            vehicleId = vehicle:getId()
        })
    end
end

Events.OnTick.Add(onTick)
