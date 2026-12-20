TOOL.Category = "Construction"
TOOL.Name = "#tool.gcad_plate.name"
TOOL.Command = nil
TOOL.ConfigName = ""

TOOL.ClientConVar = {
    side = "front",
    scope = "car",
    scale = "0.085"
}

if CLIENT then
    language.Add("tool.gcad_plate.name", "GCAD License Plate Editor")
    language.Add("tool.gcad_plate.desc", "Place and save physical GCAD license plates on vehicles.")
    language.Add("tool.gcad_plate.0", "Select front/rear and save scope, then click the vehicle's plate surface.")
end

function TOOL:LeftClick(trace)
    if not IsValid(trace.Entity) then return false end
    local ent = trace.Entity
    local class = string.lower(ent:GetClass() or "")
    local isVehicle = ent:IsVehicle()
        or string.find(class, "vehicle", 1, true)
        or string.find(class, "scar", 1, true)
        or string.find(class, "simfphys", 1, true)
        or string.find(class, "lvs", 1, true)
        or string.find(class, "glide", 1, true)
    if not isVehicle then return false end

    if CLIENT then
        local side = self:GetClientInfo("side")
        local scope = self:GetClientInfo("scope")
        local scale = math.Clamp(tonumber(self:GetClientInfo("scale")) or 0.085, 0.025, 0.2)
        local normal = trace.HitNormal:GetNormalized()
        local worldAng = normal:Angle()
        worldAng:RotateAroundAxis(worldAng:Forward(), 90)
        local localPos = ent:WorldToLocal(trace.HitPos + normal * 0.7)
        local localAng = ent:WorldToLocalAngles(worldAng)
        net.Start("GCAD_PlateEdit")
            net.WriteEntity(ent)
            net.WriteString(side)
            net.WriteString(scope)
            net.WriteVector(localPos)
            net.WriteAngle(localAng)
            net.WriteFloat(scale)
        net.SendToServer()
    end
    return true
end

function TOOL:RightClick(trace)
    if CLIENT then return true end
    return true
end

function TOOL:Reload(trace)
    if CLIENT then return true end
    return true
end

function TOOL.BuildCPanel(panel)
    panel:Help("Aim at the exact body surface where the plate should sit, then left-click.")
    panel:Help("Car settings override model defaults. Model settings apply to every vehicle with the same model on this server.")
    panel:ComboBox("Plate side", "gcad_plate_side")
        :AddChoice("Front plate", "front", true)
    -- Populate choices explicitly to keep the selected values predictable.
    local side = panel:ComboBox("Plate side", "gcad_plate_side")
    side:AddChoice("Front plate", "front")
    side:AddChoice("Rear plate", "rear")
    local scope = panel:ComboBox("Save scope", "gcad_plate_scope")
    scope:AddChoice("This car only", "car")
    scope:AddChoice("All cars of this model", "model")
    panel:NumSlider("Plate size", "gcad_plate_scale", 0.025, 0.2, 3)
    panel:Help("Tip: set the scope to Model first to establish a default, then use Car to adjust individual vehicles.")
end
