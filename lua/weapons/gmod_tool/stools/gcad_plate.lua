TOOL.Category = "Construction"
TOOL.Name = "GCAD License Plate Editor"
TOOL.Command = nil
TOOL.ConfigName = ""

TOOL.ClientConVar = {
    side = "front",
    scope = "car",
    scale = "0.085",
    pitch = "0",
    yaw = "0",
    roll = "0"
}

if CLIENT then
    language.Add("tool.gcad_plate.name", "GCAD License Plate Editor")
    language.Add("tool.gcad_plate.desc", "Move and save GCAD physical license plates.")
    language.Add("tool.gcad_plate.0", "Left-click a vehicle surface to place the selected plate. Right-click selects the other side.")
end

local function isPlateVehicle(ent)
    if not IsValid(ent) then return false end
    local class=string.lower(ent:GetClass() or "")
    return ent:IsVehicle()
        or string.find(class,"vehicle",1,true)~=nil
        or string.find(class,"scar",1,true)~=nil
        or string.find(class,"simfphys",1,true)~=nil
        or string.find(class,"lvs",1,true)~=nil
        or string.find(class,"glide",1,true)~=nil
end

function TOOL:LeftClick(trace)
    if not isPlateVehicle(trace.Entity) then return false end
    if CLIENT then return true end

    local owner=self:GetOwner()
    if not IsValid(owner) then return false end
    if not game.SinglePlayer() and not owner:IsAdmin() then return false end
    if not GMOD_CAD or not isfunction(GMOD_CAD.SavePlateOffset) then
        owner:ChatPrint("[GCAD] Plate editor service is not loaded. Check the server console.")
        return false
    end

    local ent=trace.Entity
    local side=self:GetClientInfo("side")
    local scope=self:GetClientInfo("scope")
    local scale=math.Clamp(tonumber(self:GetClientInfo("scale")) or 0.085,0.025,0.2)
    local normal=trace.HitNormal:GetNormalized()
    if normal:LengthSqr()<0.5 then return false end

    -- Save a vehicle-local transform. The client renderer converts this same
    -- transform back to world space, so the plate moves to the clicked surface.
    local hitPos=trace.HitPos + normal*0.8
    local worldAng=normal:Angle()
    worldAng:RotateAroundAxis(worldAng:Forward(),90)

    -- User-controlled orientation offsets are applied around the plate's own
    -- local axes, allowing it to be flipped or angled to match sloped bodywork.
    local pitch=math.Clamp(tonumber(self:GetClientInfo("pitch")) or 0,-180,180)
    local yaw=math.Clamp(tonumber(self:GetClientInfo("yaw")) or 0,-180,180)
    local roll=math.Clamp(tonumber(self:GetClientInfo("roll")) or 0,-180,180)
    worldAng:RotateAroundAxis(worldAng:Right(),pitch)
    worldAng:RotateAroundAxis(worldAng:Up(),yaw)
    worldAng:RotateAroundAxis(worldAng:Forward(),roll)

    local localPos=ent:WorldToLocal(hitPos)
    local localAng=ent:WorldToLocalAngles(worldAng)

    return GMOD_CAD.SavePlateOffset(owner,ent,side,scope,localPos,localAng,scale)==true
end

function TOOL:RightClick(trace)
    if CLIENT then
        local side=self:GetClientInfo("side")
        RunConsoleCommand("gcad_plate_side",side=="front" and "rear" or "front")
        return true
    end
    return true
end

function TOOL:Reload(trace)
    if CLIENT then
        local scope=self:GetClientInfo("scope")
        RunConsoleCommand("gcad_plate_scope",scope=="car" and "model" or "car")
        return true
    end
    return true
end

function TOOL.BuildCPanel(panel)
    panel:Help("Left-click directly on the vehicle body where the selected plate should be mounted.")
    panel:Help("The plate is moved to the clicked position immediately and saved in this server's SQLite database.")
    local side=panel:ComboBox("Plate side","gcad_plate_side")
    side:AddChoice("Front plate","front")
    side:AddChoice("Rear plate","rear")
    local scope=panel:ComboBox("Save scope","gcad_plate_scope")
    scope:AddChoice("This car only","car")
    scope:AddChoice("All cars of this model","model")
    panel:NumSlider("Plate size","gcad_plate_scale",0.025,0.2,3)
    panel:Help("Orientation is relative to the clicked surface. Adjust these angles to make the plate face the correct direction.")
    panel:NumSlider("Tilt / pitch","gcad_plate_pitch",-180,180,0)
    panel:NumSlider("Turn / yaw","gcad_plate_yaw",-180,180,0)
    panel:NumSlider("Spin / roll","gcad_plate_roll",-180,180,0)
    panel:Help("Left-click: place plate | Right-click: switch front/rear | Reload: switch car/model save scope. Set angles before placing.")
    panel:Help("Individual car placement overrides the model-wide placement.")
end
