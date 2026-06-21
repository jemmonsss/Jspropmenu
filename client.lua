local isMenuOpen = false
local previewProp = nil
local currentModel = nil
local currentQuat = nil  -- Store the current quaternion for rotation
local previewInitialZ = nil  -- Store the initial Z position of the preview prop
local rotationDummy = nil  -- (Unused in this version)

-- Use prop categories directly from config.lua
local propCategories = Config.PropCategories

-- Helper: convert rotation to a directional vector
function RotToVec(rot)
    local radZ = math.rad(rot.z)
    local radX = math.rad(rot.x)
    local absX = math.abs(math.cos(radX))
    return vector3(-math.sin(radZ) * absX, math.cos(radZ) * absX, math.sin(radX))
end

-- Helper: get location from the crosshair using a raycast from the camera
function GetCrosshairCoords()
    local camCoords = GetGameplayCamCoord()
    local camRot = GetGameplayCamRot(2)
    local forwardVector = RotToVec(camRot)
    local rayLength = 1000.0
    local rayEnd = camCoords + (forwardVector * rayLength)
    local rayHandle = StartShapeTestRay(camCoords.x, camCoords.y, camCoords.z, rayEnd.x, rayEnd.y, rayEnd.z, -1, PlayerPedId(), 0)
    local _, hit, endCoords, _, _ = GetShapeTestResult(rayHandle)
    if hit == 1 then
        return endCoords
    end
    return nil
end

-- Helper: show notification to the player
function ShowNotification(text)
    SetNotificationTextEntry("STRING")
    AddTextComponentString(text)
    DrawNotification(false, false)
end

-- Helper: Check if the player is allowed to clear a given entity type using whitelist
function IsPlayerAllowedToClear(entityType)
    if entityType == "props" then
        return true
    end
    local myId = tostring(GetPlayerServerId(PlayerId()))
    local whitelist = (Config.ClearWhitelist and Config.ClearWhitelist[entityType]) or {}
    for _, allowedId in ipairs(whitelist) do
        if myId == allowedId then
            return true
        end
    end
    return false
end

-- Register key mapping using Config.DefaultKeybind from config.lua
RegisterKeyMapping('openpropmenu', 'Open Prop Menu', 'keyboard', Config.DefaultKeybind)

-- Toggle the prop menu (command & keybind support)
RegisterCommand('openpropmenu', function()
    TogglePropMenu()
end, false)

function TogglePropMenu()
    isMenuOpen = not isMenuOpen
    SetNuiFocus(isMenuOpen, isMenuOpen)
    if isMenuOpen then
        SendNUIMessage({
            action = "open",
            categories = propCategories
        })
    else
        SendNUIMessage({action = "close"})
        CleanupPreview()
    end
end

-- Cleanup preview object and clear stored quaternion and initial Z
function CleanupPreview()
    if previewProp then
        DeleteObject(previewProp)
        previewProp = nil
        currentModel = nil
    end
    currentQuat = nil
    previewInitialZ = nil
end

-- Spawn a preview prop from NUI selection
RegisterNUICallback('spawnPreview', function(data, cb)
    local model = data.model
    if not model or model == "" then
        cb({status = "error", message = "No model selected"})
        return
    end
    if previewProp then
        DeleteObject(previewProp)
        previewProp = nil
    end
    currentModel = model
    local modelHash = GetHashKey(model)
    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do
        Citizen.Wait(10)
    end
    local playerCoords = GetEntityCoords(PlayerPedId())
    previewProp = CreateObject(modelHash, playerCoords.x, playerCoords.y, playerCoords.z, false, false, false)
    -- Disable collision on the preview prop so it doesn't interfere with gameplay.
    SetEntityCollision(previewProp, false, false)
    previewInitialZ = playerCoords.z  -- Store initial Z for relative height adjustments
    cb({status = "success", message = "Preview updated"})
end)

-- Update prop rotation by setting its quaternion directly and store the quaternion
RegisterNUICallback('updateRotation', function(data, cb)
    if not previewProp then
        cb({status = "error", message = "No preview available"})
        return
    end
    local rotation = tonumber(data.rotation) or 0.0
    local rad = math.rad(rotation)
    local sinHalf = math.sin(rad / 2)
    local cosHalf = math.cos(rad / 2)
    SetEntityQuaternion(previewProp, 0.0, 0.0, sinHalf, cosHalf)
    currentQuat = {0.0, 0.0, sinHalf, cosHalf}
    cb({status = "success", message = "Rotation updated using quaternion"})
end)

-- Update prop height by adjusting the Z coordinate relative to the initial height.
RegisterNUICallback('updateHeight', function(data, cb)
    if not previewProp or not previewInitialZ then
        cb({status = "error", message = "No preview available"})
        return
    end
    local sliderValue = tonumber(data.height) or 50  -- Slider expected to be 0-100, 50 is neutral.
    local offset = (sliderValue - 50) / 100  -- Adjusts to about ±0.5 units; change divisor for different sensitivity.
    local newZ = previewInitialZ + offset
    local pos = GetEntityCoords(previewProp)
    SetEntityCoords(previewProp, pos.x, pos.y, newZ, false, false, false, true)
    cb({status = "success", message = "Height updated"})
end)

-- Start position mode so player can aim and press E to set the position
RegisterNUICallback('startPositionMode', function(data, cb)
    if not previewProp then
        cb({status = "error", message = "No preview available"})
        return
    end
    isMenuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({action = "close"})
    ShowNotification("Aim where you want the prop to be placed and press E to confirm position.")
    Citizen.CreateThread(function()
        local positionSet = false
        while not positionSet do
            Citizen.Wait(0)
            if IsControlJustPressed(0, 38) then
                local newPos = GetCrosshairCoords()
                if newPos then
                    SetEntityCoords(previewProp, newPos.x, newPos.y, newPos.z, false, false, false, true)
                    positionSet = true
                    ShowNotification("Position updated.")
                else
                    ShowNotification("Could not determine position, try aiming again.")
                end
            end
        end
        isMenuOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = "open",
            categories = propCategories
        })
    end)
    cb({status = "success", message = "Position mode started"})
end)

-- Confirm and place prop without cloning (retain rotation and height)
RegisterNUICallback('confirmProp', function(data, cb)
    if not previewProp then
        cb({status = "error", message = "No preview available to confirm"})
        return
    end
    -- Re-enable collision so the confirmed prop behaves normally.
    SetEntityCollision(previewProp, true, true)
    SetEntityAsMissionEntity(previewProp, true, true)
    if IsEntityAttached(previewProp) then
        DetachEntity(previewProp, true, true)
    end
    previewProp = nil
    currentModel = nil
    currentQuat = nil
    previewInitialZ = nil
    cb({status = "success", message = "Prop placed successfully"})
end)

-- Close menu callback
RegisterNUICallback('close', function(data, cb)
    isMenuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({action = "close"})
    CleanupPreview()
    cb('ok')
end)

-- Helper function to clone an object (unused in this approach)
function CloneObject(object, networked)
    local coords = GetEntityCoords(object)
    local heading = GetEntityHeading(object)
    local model = GetEntityModel(object)
    return CreateObject(model, coords.x, coords.y, coords.z, networked, true, false)
end

-- ===========================================
-- Clear Area Functionality (Only allow props)
-- ===========================================
function ClearAreaEntities(entityType, radius)
    local playerCoords = GetEntityCoords(PlayerPedId())
    local pool = {}
    if entityType == "peds" then
        pool = GetGamePool("CPed")
    elseif entityType == "cars" then
        pool = GetGamePool("CVehicle")
    elseif entityType == "props" then
        pool = GetGamePool("CObject")
    end
    for _, entity in ipairs(pool) do
        if DoesEntityExist(entity) then
            local entCoords = GetEntityCoords(entity)
            local dist = #(playerCoords - entCoords)
            if dist <= radius then
                if entityType == "peds" then
                    if entity ~= PlayerPedId() then
                        SetEntityAsMissionEntity(entity, true, true)
                        DeleteEntity(entity)
                    end
                else
                    SetEntityAsMissionEntity(entity, true, true)
                    DeleteEntity(entity)
                end
            end
        end
    end
end

-- NUI callback to clear area (only props allowed)
RegisterNUICallback('clearArea', function(data, cb)
    local entityType = data.entityType  -- Expected: "props" only.
    local radius = tonumber(data.radius) or 50.0

    if entityType ~= "props" then
        cb({status = "error", message = "Clearing is only allowed for props"})
        return
    end

    ClearAreaEntities(entityType, radius)
    cb({status = "success", message = "Cleared " .. entityType .. " within radius " .. radius})
end)
