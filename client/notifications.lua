-- PhonePeek uses a 4.2 second CSS animation. Keep this duration in sync
-- with web/src/components/Notifications/Notifications.css.
local PEEK_DURATION = 4200
local layerWarning = false

local function raiseNotificationLayer()
    -- Phone notifications must stay above passive HUD resources without
    -- acquiring keyboard/mouse focus. Some older artifacts lack the Lua alias.
    local ok = false
    if type(SetNuiZindex) == 'function' then
        ok = pcall(SetNuiZindex, 10)
    end
    if not ok then
        ok = pcall(function() Citizen.InvokeNative(0x3734AAFF, 10) end)
    end
    if not ok and not layerWarning then
        layerWarning = true
        print('[oph3z-phone] NUI layer native unavailable; HUD dimming remains enabled')
    end
end

exports('IsHudOverlayVisible', function()
    return Phone.isOpen == true or (Phone.notificationPeekUntil or 0) > GetGameTimer()
end)

RegisterNUICallback('phone:notifications:get', function(_, cb)
    cb(TriggerCallback('oph3z-phone:server:notifications:get') or {})
end)

RegisterNUICallback('phone:notifications:read', function(data, cb)
    cb(TriggerCallback('oph3z-phone:server:notifications:read', data) or false)
end)

RegisterNUICallback('phone:notifications:clear', function(data, cb)
    cb(TriggerCallback('oph3z-phone:server:notifications:clear', data) or false)
end)

RegisterNetEvent('oph3z-phone:client:notify', function(item)
    if item then
        if not Phone.isOpen then
            Phone.notificationPeekUntil = GetGameTimer() + PEEK_DURATION
            raiseNotificationLayer()
        end
        SendNUIMessage({ action = 'phone:notify', data = item })
    end
end)

RegisterNetEvent('oph3z-phone:client:notifRefresh', function()
    SendNUIMessage({ action = 'phone:notifRefresh' })
end)