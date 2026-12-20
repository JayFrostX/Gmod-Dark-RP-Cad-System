GMOD_CAD=GMOD_CAD or {} local CAD=GMOD_CAD local frame,currentData,callList,peopleList,unitLabel,activeList local callNoticeUntil,callNoticeID=0,nil
local function action(a,...) net.Start('GCAD_Action') net.WriteString(a) local v={...} if a=='new_call' then for i=1,3 do net.WriteString(tostring(v[i] or '')) end elseif a=='call_status' then net.WriteUInt(tonumber(v[1]) or 0,16) net.WriteString(v[2] or '') elseif a=='delete_call' then net.WriteUInt(tonumber(v[1]) or 0,16) elseif a=='add_charge' then net.WriteString(tostring(v[1] or '')) net.WriteString(tostring(v[2] or '')) else net.WriteString(tostring(v[1] or '')) end net.SendToServer() end
local function close() if IsValid(frame) then frame:Close() end frame=nil callList=nil peopleList=nil unitLabel=nil activeList=nil net.Start('GCAD_Close') net.SendToServer() end
local function btn(p,t,x,y,w,h,fn) local b=vgui.Create('DButton',p) b:SetPos(x,y) b:SetSize(w,h) b:SetText(t) b:SetFont('DermaDefaultBold') b:SetTextColor(Color(225,242,250)) b.Paint=function(self,pw,ph) local col=self:IsDown() and Color(15,105,145) or (self:IsHovered() and Color(30,105,140) or Color(23,57,78)) draw.RoundedBox(5,0,0,pw,ph,col) surface.SetDrawColor(65,165,205,110) surface.DrawOutlinedRect(0,0,pw,ph,1) end b.DoClick=fn return b end
local function lbl(p,t,x,y,w,h,font) local l=vgui.Create('DLabel',p) l:SetPos(x,y) l:SetSize(w,h) l:SetText(t) l:SetFont(font or 'DermaDefault') l:SetTextColor(Color(220,235,245)) return l end
local function refreshLists() if IsValid(callList) then callList:Clear() for _,c in ipairs(currentData.calls or {}) do callList:AddLine(c.id,c.title,c.location,c.status,c.assigned) end end if IsValid(peopleList) then peopleList:Clear() for _,x in ipairs(currentData.people or {}) do peopleList:AddLine(x.name,x.steamid,x.wanted and 'YES' or 'NO',x.unitStatus or 'AVAILABLE') end end if IsValid(unitLabel) then unitLabel:SetText('Current: '..tostring(currentData.unitStatus or 'AVAILABLE')..(currentData.isActive and '  •  ACTIVE' or '  •  NOT SIGNED IN')) end if IsValid(activeList) then activeList:Clear() for _,x in ipairs(currentData.activeUnits or {}) do activeList:AddLine(x.name,x.status or 'AVAILABLE',x.steamid) end end end
local function terminal() if IsValid(frame) then frame:Remove() end frame=vgui.Create('DFrame') frame.login=true frame.isTerminal=true frame:SetSize(math.min(ScrW()-60,1050),math.min(ScrH()-60,680)) frame:Center() frame:SetTitle('') frame:MakePopup() frame:ShowCloseButton(false) frame.Paint=function(s,w,h) draw.RoundedBox(8,0,0,w,h,Color(8,16,27)) draw.RoundedBox(8,3,3,w-6,h-6,Color(14,27,42)) surface.SetDrawColor(40,140,185,150) surface.DrawOutlinedRect(2,2,w-4,h-4,2) end local w,h=frame:GetSize() lbl(frame,'MOBILE DATA TERMINAL  //  POLICE CAD',24,12,w-200,34,'DermaLarge') btn(frame,'POWER OFF [ ]',w-145,14,120,28,close) local sheet=vgui.Create('DPropertySheet',frame) sheet:SetPos(16,58) sheet:SetSize(w-32,h-74)
local d=vgui.Create('DPanel',sheet) d.Paint=function(s,pw,ph) draw.RoundedBox(4,0,0,pw,ph,Color(16,29,44)) end local list=vgui.Create('DListView',d) callList=list list:SetPos(10,10) list:SetSize(w-85,h-205) list:SetDataHeight(28) for _,c in ipairs({'ID','CALL','LOCATION','STATUS','UNIT'}) do list:AddColumn(c) end for _,c in ipairs(currentData.calls or {}) do list:AddLine(c.id,c.title,c.location,c.status,c.assigned) end local t=vgui.Create('DTextEntry',d) t:SetPos(12,h-175) t:SetSize(190,28) t:SetPlaceholderText('Call title') local loc=vgui.Create('DTextEntry',d) loc:SetPos(210,h-175) loc:SetSize(190,28) loc:SetPlaceholderText('Location') local det=vgui.Create('DTextEntry',d) det:SetPos(408,h-175) det:SetSize(270,28) det:SetPlaceholderText('Details') btn(d,'CREATE CALL',12,h-138,130,30,function() action('new_call',t:GetValue(),det:GetValue(),loc:GetValue()) timer.Simple(.25,function() if IsValid(frame) then net.Start('GCAD_BootDone') net.SendToServer() end end) end) btn(d,'ENROUTE',152,h-138,110,30,function() local n=list:GetSelectedLine() if n then action('call_status',list:GetLine(n):GetValue(1),'ENROUTE') end end) btn(d,'ON SCENE',270,h-138,110,30,function() local n=list:GetSelectedLine() if n then action('call_status',list:GetLine(n):GetValue(1),'ONSCENE') end end) btn(d,'CLOSE CALL',388,h-138,110,30,function() local n=list:GetSelectedLine() if n then action('call_status',list:GetLine(n):GetValue(1),'CLOSED') end end) btn(d,'DELETE CALL',506,h-138,120,30,function() local n=list:GetSelectedLine() if n then Derma_Query('Permanently delete this call?','Delete CAD Call','DELETE',function() action('delete_call',list:GetLine(n):GetValue(1)) end,'CANCEL') end end) sheet:AddSheet('DISPATCH',d,'icon16/table.png')
local u=vgui.Create('DPanel',sheet) u.Paint=function(s,pw,ph) draw.RoundedBox(4,0,0,pw,ph,Color(16,29,44)) end lbl(u,'UNIT STATUS',20,20,300,32,'DermaLarge') for i,s in ipairs({'AVAILABLE','ENROUTE','ONSCENE','BUSY','OFF_DUTY'}) do btn(u,s,20+(i-1)*145,112,135,36,function() action('unit_status',s) end) end local officerName=vgui.Create('DTextEntry',u) officerName:SetPos(20,65) officerName:SetSize(260,32) officerName:SetPlaceholderText('Enter your officer name / callsign') officerName:SetText(currentData.activeName or currentData.identity or '') btn(u,'SIGN IN ACTIVE',295,65,155,32,function() action('officer_active',officerName:GetValue()) end) btn(u,'GO OFF DUTY',460,65,140,32,function() action('officer_off','') end) unitLabel=lbl(u,'Current: '..tostring(currentData.unitStatus or 'AVAILABLE'),20,160,600,28,'DermaLarge') lbl(u,'ACTIVE OFFICERS',20,205,300,28,'DermaLarge') activeList=vgui.Create('DListView',u) activeList:SetPos(20,240) activeList:SetSize(math.min(w-100,760),math.max(120,h-355)) activeList:SetDataHeight(26) activeList:AddColumn('OFFICER / CALLSIGN') activeList:AddColumn('UNIT STATUS') activeList:AddColumn('STEAMID64') sheet:AddSheet('UNIT STATUS',u,'icon16/user.png')
local l=vgui.Create('DPanel',sheet) l.Paint=function(s,pw,ph) draw.RoundedBox(4,0,0,pw,ph,Color(16,29,44)) end lbl(l,'REGISTRY LOOKUP',20,20,400,32,'DermaLarge') local p=vgui.Create('DTextEntry',l) p:SetPos(20,70) p:SetSize(280,32) p:SetPlaceholderText('License plate') btn(l,'SEARCH PLATE',310,70,140,32,function() action('lookup_plate',p:GetValue()) end) local person=vgui.Create('DTextEntry',l) person:SetPos(20,120) person:SetSize(280,32) person:SetPlaceholderText('Name / SteamID64') btn(l,'SEARCH PERSON',310,120,140,32,function() action('lookup_person',person:GetValue()) end) local charge=vgui.Create('DTextEntry',l) charge:SetPos(20,170) charge:SetSize(280,32) charge:SetPlaceholderText('Charge / offense description') btn(l,'ADD CHARGE',310,170,140,32,function() action('add_charge',person:GetValue(),charge:GetValue()) end) sheet:AddSheet('LOOKUP',l,'icon16/magnifier.png')
local pe=vgui.Create('DPanel',sheet) pe.Paint=function(s,pw,ph) draw.RoundedBox(4,0,0,pw,ph,Color(16,29,44)) end local pl=vgui.Create('DListView',pe) peopleList=pl pl:SetPos(12,12) pl:SetSize(w-90,h-125) pl:SetDataHeight(28) pl:AddColumn('NAME') pl:AddColumn('STEAMID64') pl:AddColumn('WANTED') pl:AddColumn('UNIT STATUS') sheet:AddSheet('PERSONNEL',pe,'icon16/group.png') unitLabel=unitLabel or nil frame.isTerminal=true refreshLists() end
local function boot(identity)
    if IsValid(frame) then frame:Remove() end
    frame=vgui.Create('DFrame')
    frame:SetSize(math.min(ScrW()-80,900),560)
    frame:Center()
    frame:SetTitle('')
    frame:MakePopup()
    frame:ShowCloseButton(false)
    local started=SysTime()
    local duration=math.max(5,CAD.Config.BootDuration or 7.5)
    local status
    local progress
    local logLines={
        '[ OK ]  POWER RAILS ................. STABLE',
        '[ OK ]  LOCAL DATABASE .............. CONNECTED',
        '[ OK ]  DISPATCH CORE ............... LOADED',
        '[ OK ]  PERSONNEL REGISTRY .......... READY',
        '[ OK ]  VEHICLE REGISTRY ............ READY',
        '[ OK ]  RADIO INTERFACE ............ STANDBY',
        '[ OK ]  SECURE SESSION .............. VERIFIED'
    }
    frame.Paint=function(self,w,h)
        local elapsed=SysTime()-started
        draw.RoundedBox(8,0,0,w,h,Color(2,8,15))
        draw.RoundedBox(8,4,4,w-8,h-8,Color(7,18,30))
        surface.SetDrawColor(35,145,190,210) surface.DrawOutlinedRect(3,3,w-6,h-6,2)
        surface.SetDrawColor(22,75,105,160) surface.DrawOutlinedRect(12,12,w-24,h-24,1)
        -- Subtle moving scan lines and terminal glow.
        for y=18, h-18, 5 do
            surface.SetDrawColor(80,155,185, y%10==0 and 7 or 3)
            surface.DrawRect(14,y,w-28,1)
        end
        local scanY=18+((elapsed*95)%(h-36))
        surface.SetDrawColor(55,190,230,18) surface.DrawRect(14,scanY,w-28,3)
        -- CAD insignia.
        draw.RoundedBox(8,28,28,74,74,Color(12,48,68))
        surface.SetDrawColor(65,190,225,230) surface.DrawOutlinedRect(28,28,74,74,2)
        draw.SimpleText('CAD','DermaLarge',65,52,Color(150,225,245),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        draw.SimpleText('PUBLIC SAFETY NETWORK','DermaDefaultBold',120,34,Color(95,190,220),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        draw.SimpleText('MOBILE DATA TERMINAL  /  SYSTEM STARTUP','DermaLarge',120,54,Color(225,240,248),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        draw.SimpleText('BUILD '..tostring(CAD.Version or '1.0.0')..'    |    SECURE LOCAL SESSION    |    TERMINAL ID: GCAD-01','DermaDefault',120,88,Color(115,155,175),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        surface.SetDrawColor(35,105,135,150) surface.DrawLine(28,120,w-28,120)
        draw.SimpleText('INITIALIZATION SEQUENCE','DermaDefaultBold',32,140,Color(120,205,230),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        draw.SimpleText('OPERATOR: '..string.upper(tostring(identity or 'UNKNOWN')),'DermaDefaultBold',w-32,140,Color(190,215,228),TEXT_ALIGN_RIGHT,TEXT_ALIGN_TOP)
        draw.SimpleText('SYSTEM DIAGNOSTICS','DermaDefaultBold',32,188,Color(120,205,230),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        draw.SimpleText('NETWORK: LOCAL  |  DATABASE: SQLITE  |  ENCRYPTION: SESSION-BOUND','DermaDefault',32,h-104,Color(105,145,165),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        draw.SimpleText('DO NOT POWER OFF DURING INITIALIZATION','DermaDefaultBold',w-32,h-104,Color(180,105,95),TEXT_ALIGN_RIGHT,TEXT_ALIGN_TOP)
        draw.SimpleText('GCAD // DISPATCH TECHNOLOGY DIVISION','DermaDefault',32,h-34,Color(75,120,145),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
        draw.SimpleText('STATUS: '..(elapsed>=duration and 'READY FOR OPERATOR LOGIN' or 'BOOTING'), 'DermaDefaultBold',w-32,h-34,elapsed>=duration and Color(100,225,155) or Color(235,190,95),TEXT_ALIGN_RIGHT,TEXT_ALIGN_TOP)
    end
    local log=vgui.Create('DPanel',frame)
    log:SetPos(32,218)
    log:SetSize(500,190)
    log.Paint=function(self,w,h)
        draw.RoundedBox(4,0,0,w,h,Color(3,12,20,230))
        surface.SetDrawColor(35,95,120,180) surface.DrawOutlinedRect(0,0,w,h,1)
    end
    local logLabels={}
    for i,line in ipairs(logLines) do
        local row=lbl(log,line,12,10+(i-1)*24,475,20,'DermaDefault')
        row:SetTextColor(Color(105,205,155))
        logLabels[i]=row
        row:SetAlpha(0)
    end
    local side=vgui.Create('DPanel',frame)
    side:SetPos(550,218)
    side:SetSize(318,190)
    side.Paint=function(self,w,h)
        draw.RoundedBox(4,0,0,w,h,Color(5,15,25,230))
        surface.SetDrawColor(35,95,120,180) surface.DrawOutlinedRect(0,0,w,h,1)
        draw.SimpleText('HARDWARE / SERVICE CHECK','DermaDefaultBold',12,12,Color(120,205,230))
        local checks={{'POWER','ONLINE'},{'DATABASE','READY'},{'DISPATCH','LOADED'},{'PERSONNEL','SYNCED'},{'VEHICLE LINK','STANDBY'}}
        for i,v in ipairs(checks) do
            local done=(SysTime()-started)/duration>=(i/6)
            draw.SimpleText(v[1], 'DermaDefault',12,40+(i-1)*27,Color(155,180,195))
            draw.SimpleText(done and v[2] or 'CHECKING', 'DermaDefaultBold',w-12,40+(i-1)*27,done and Color(95,220,150) or Color(220,175,90),TEXT_ALIGN_RIGHT)
        end
    end
    status=lbl(frame,'POWER-ON SELF TEST',32,426,500,24,'DermaDefaultBold')
    status:SetTextColor(Color(145,215,235))
    progress=vgui.Create('DProgress',frame)
    progress:SetPos(32,458)
    progress:SetSize(836,14)
    progress:SetFraction(0)
    local percent=lbl(frame,'0%',32,480,100,20,'DermaDefaultBold')
    percent:SetTextColor(Color(145,215,235))
    local loginButton
    frame.Think=function(self)
        if not IsValid(self) then return end
        local fraction=math.Clamp((SysTime()-started)/duration,0,1)
        progress:SetFraction(fraction)
        percent:SetText(math.floor(fraction*100)..'%')
        local stages={
            {0.12,'POWER-ON SELF TEST'},
            {0.28,'MOUNTING LOCAL CAD DATABASE'},
            {0.44,'LOADING DISPATCH AND CALL MANAGEMENT'},
            {0.60,'VERIFYING PERSONNEL REGISTRY'},
            {0.76,'INITIALIZING VEHICLE / PLATE SERVICES'},
            {0.90,'VERIFYING OPERATOR SESSION'},
            {1,'SYSTEM READY - AWAITING LOGIN'}
        }
        local stage=stages[1]
        for _,entry in ipairs(stages) do if fraction>=entry[1] then stage=entry end end
        status:SetText(stage[2])
        for i,row in ipairs(logLabels) do
            row:SetAlpha(math.Clamp((fraction-(i-1)*0.12)*900,0,255))
        end
        if fraction>=1 and not IsValid(loginButton) then
            loginButton=btn(self,'AUTHENTICATE  /  LOGIN AS '..string.upper(tostring(identity or 'OPERATOR')),self:GetWide()/2-190,510,380,34,function()
                if IsValid(self) then self.login=true end
                net.Start('GCAD_BootDone')
                net.SendToServer()
            end)
        end
    end
end

net.Receive('GCAD_Open',function() boot(net.ReadString()) end) net.Receive('GCAD_Data',function() currentData=net.ReadTable() or {} if IsValid(frame) then if frame.isTerminal then refreshLists() elseif frame.login then terminal() end end end) 
local function showPersonRecord(data)
    if not istable(data) then return end
    local win=vgui.Create('DFrame')
    win:SetSize(760,560) win:Center() win:SetTitle('PERSON RECORD  //  '..tostring(data.name or 'UNKNOWN')) win:MakePopup()
    local model=vgui.Create('DModelPanel',win)
    model:SetPos(12,35) model:SetSize(270,480)
    local mdl=data.model or 'models/player/kleiner.mdl'
    model:SetModel(mdl)
    local ent=model:GetEntity()
    if IsValid(ent) then
        local mn,mx=ent:GetRenderBounds()
        local size=mx-mn
        model:SetFOV(35)
        model:SetCamPos(Vector(size.x,size.y,-size.z)*0.8)
        model:SetLookAt((mn+mx)*0.5)
    end
    local info=vgui.Create('DPanel',win) info:SetPos(295,35) info:SetSize(450,480)
    info.Paint=function(self,w,h) draw.RoundedBox(4,0,0,w,h,Color(16,29,44)) end
    lbl(info,'IDENTITY',14,12,400,26,'DermaLarge')
    lbl(info,'Name: '..tostring(data.name or 'Unknown'),14,48,420,22)
    lbl(info,'SteamID64: '..tostring(data.steamid or 'Unknown'),14,74,420,22)
    lbl(info,'Status: '..(data.online and 'ONLINE' or 'OFFLINE')..(data.wanted and '  •  WANTED' or ''),14,100,420,22)
    lbl(info,'REGISTERED VEHICLES / PLATES',14,140,420,26,'DermaLarge')
    local plates=vgui.Create('DListView',info) plates:SetPos(14,170) plates:SetSize(410,100) plates:AddColumn('PLATE') plates:AddColumn('VEHICLE') 
    for _,v in ipairs(data.vehicles or {}) do plates:AddLine(v.plate or '',v.class or v.model or '') end
    lbl(info,'CHARGE HISTORY',14,285,420,26,'DermaLarge')
    local charges=vgui.Create('DListView',info) charges:SetPos(14,315) charges:SetSize(410,145) charges:AddColumn('CHARGE / OFFENSE') charges:AddColumn('DATE')
    for _,v in ipairs(data.charges or {}) do charges:AddLine(v.description or '',v.date or '') end
end
net.Receive('GCAD_PersonRecord',function() showPersonRecord(net.ReadTable() or {}) end)
net.Receive('GCAD_Notice',function() notification.AddLegacy(net.ReadString(),NOTIFY_GENERIC,4) surface.PlaySound('buttons/button15.wav') end)
net.Receive('GCAD_911Notice',function() callNoticeID=net.ReadUInt(16) callNoticeUntil=CurTime()+3 surface.PlaySound('buttons/button17.wav') end)
hook.Add('HUDPaint','GCAD_911Confirmation',function()
    if not callNoticeUntil or CurTime()>callNoticeUntil then return end
    local remaining=math.Clamp((callNoticeUntil-CurTime())/3,0,1)
    local w,h=360,76 local x=(ScrW()-w)/2 local y=ScrH()*0.16
    draw.RoundedBox(8,x,y,w,h,Color(12,20,29,235))
    surface.SetDrawColor(205,35,40,255) surface.DrawOutlinedRect(x,y,w,h,2)
    draw.SimpleText('911 CALL PLACED','DermaLarge',ScrW()/2,y+12,Color(255,70,70),TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP)
    draw.SimpleText('Dispatch has received call #'..tostring(callNoticeID),'DermaDefaultBold',ScrW()/2,y+48,Color(235,240,245),TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP)
    surface.SetDrawColor(210,35,40,255) surface.DrawRect(x,y+h-4,w*remaining,4)
end)
local function toggleCAD() local p=LocalPlayer() if not IsValid(p) then return end if IsValid(frame) then close() return end if CAD.Config and CAD.Config.RequireVehicle and not game.SinglePlayer() and not IsValid(p:GetVehicle()) then notification.AddLegacy('Enter a vehicle to access CAD.',NOTIFY_ERROR,3) return end net.Start('GCAD_Action') net.WriteString('request_open') net.SendToServer() end
concommand.Add('gcad_toggle',toggleCAD)
local function getToggleKey()
    return cookie.GetNumber('gcad_toggle_key', (CAD.Config and CAD.Config.ToggleKey) or KEY_RBRACKET)
end

local gcadToggleWasDown=false
local gcadLastToggle=0
local function tryToggleCAD()
    if CurTime()-gcadLastToggle<0.35 then return end
    gcadLastToggle=CurTime()
    toggleCAD()
end
-- Keep the event hook for normal key events, plus a polling fallback because
-- some GMod input contexts do not deliver PlayerButtonDown to client Lua.
hook.Add('PlayerButtonDown','GCAD_Toggle',function(p,key)
    if p~=LocalPlayer() or key~=getToggleKey() then return end
    tryToggleCAD()
end)
hook.Add('Think','GCAD_ToggleKeyPoll',function()
    local key=getToggleKey()
    if not key or key<=0 then gcadToggleWasDown=false return end
    local down=input.IsKeyDown(key)
    if down and not gcadToggleWasDown then
        local focus=vgui.GetKeyboardFocus()
        local typing=IsValid(focus) and (focus:GetClassName()=='TextEntry' or focus:GetClassName()=='DTextEntry')
        if not typing then tryToggleCAD() end
    end
    gcadToggleWasDown=down
end)

hook.Add('PopulateToolMenu','GCAD_AddKeybindMenu',function()
    spawnmenu.AddToolMenuOption('Utilities','User','GCAD_Keybind','Police CAD','','',function(panel)
        panel:ClearControls()
        panel:Help('Choose the keyboard key used to open or close the in-vehicle CAD.')
        local binder=vgui.Create('DBinder',panel)
        binder:SetValue(getToggleKey())
        binder:SetTall(28)
        binder.OnChange=function(self,num)
            if not num or num<=0 then return end
            -- DBinder:SetValue() fires OnChange itself. Do not call SetValue
            -- from this callback or it will recurse until the Lua stack overflows.
            cookie.Set('gcad_toggle_key',tostring(num))
        end
        panel:AddItem(binder)
        local reset=panel:Button('Reset to ]')
        reset.DoClick=function()
            cookie.Set('gcad_toggle_key',tostring(KEY_RBRACKET))
            binder:SetValue(KEY_RBRACKET)
        end
        panel:Help('Press the selected key to open or close CAD. The selected key is saved locally.')
    end)
end)

local GCAD911Markers = GCAD911Markers or {}
net.Receive('GCAD_911Marker',function()
    local id=net.ReadUInt(16)
    local x,y,z=net.ReadFloat(),net.ReadFloat(),net.ReadFloat()
    local active=net.ReadBool()
    if active then GCAD911Markers[id]={pos=Vector(x,y,z),created=CurTime()} else GCAD911Markers[id]=nil end
end)
hook.Add('PostDrawTranslucentRenderables','GCAD_911Markers',function()
    local ply=LocalPlayer()
    if not IsValid(ply) then return end
    cam.IgnoreZ(true)
    for id,marker in pairs(GCAD911Markers) do
            local pos=marker.pos
            local top=pos+Vector(0,0,220)
            render.SetColorMaterial()
            render.DrawBeam(pos+Vector(0,0,8),top,7,0,1,Color(255,15,25,255))
            render.DrawSprite(pos+Vector(0,0,12),48,48,Color(255,10,20,255))
            local ang=Angle(0,ply:EyeAngles().y-90,90)
            cam.Start3D2D(top,ang,0.34)
                draw.SimpleText('911 CALL #'..tostring(id),'DermaLarge',2,2,Color(0,0,0,255),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
                draw.SimpleText('911 CALL #'..tostring(id),'DermaLarge',0,0,Color(255,35,35),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
                draw.SimpleText('EXACT CALL LOCATION','DermaDefaultBold',0,38,Color(255,130,130),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
            cam.End3D2D()
    end
    cam.IgnoreZ(false)
end)


-- Clientside physical plates. SCars models are registered by their actual model paths.
-- Prefer model-authored attachment points when present; use each model's own OBB as fallback.
local GCADPlateEntities = GCADPlateEntities or {}
local GCAD_SCARS_MODELS = {
    ["models/dean/gtaiv/vehicles/comet_sep.mdl"]=true,
    ["models/Vigilante8/stagpickup1.mdl"]=true, ["models/Splayn/cadillac.mdl"]=true,
    ["models/Vigilante8/clydesdale1.mdl"]=true, ["models/tiggomods/vehicles/humvee.mdl"]=true,
    ["models/huntley1.mdl"]=true, ["models/Splayn/ford_mustang_fastback_gt.mdl"]=true,
    ["models/seat_m/seat_02.mdl"]=true, ["models/Splayn/belair.mdl"]=true,
    ["models/bobcat.mdl"]=true, ["models/DIPRIP/Ratmobile/Ratmobile.mdl"]=true,
    ["models/DIPRIP/Hedgehog/Hedgehog.mdl"]=true, ["models/Splayn/chevy66.mdl"]=true,
    ["models/dean/gtaiv/vehicles/banshee_sep.mdl"]=true, ["models/DIPRIP/Chaos126p/Chaos126p.mdl"]=true,
    ["models/Splayn/camaro_wow.mdl"]=true, ["models/delorean_prop.mdl"]=true,
    ["models/Splayn/studebaker_lark.mdl"]=true, ["models/Splayn/impala88_sep.mdl"]=true,
    ["models/Borderlands/Bus/bus.mdl"]=true, ["models/Splayn/fordgt.mdl"]=true,
    ["models/Splayn/cars/police_imp1.mdl"]=true, ["models/Splayn/hummer_h2.mdl"]=true,
    ["models/sabregt_sep.mdl"]=true, ["models/taxi1.mdl"]=true,
    ["models/Vigilante8/mothtruck.mdl"]=true, ["models/tiggogm/vehicles/yamahayfz450.mdl"]=true,
    ["models/tiggomods/vehicles/ferrari360.mdl"]=true, ["models/tiggomods/vehicles/fordmustang1.mdl"]=true,
    ["models/tiggomods/vehicles/FerrariF430.mdl"]=true, ["models/tiggomods/vehicles/1996corvette.mdl"]=true,
    ["models/tiggomods/tanks/m1a1/body.mdl"]=true, ["models/tiggomods/vehicles/suprarz.mdl"]=true,
    ["models/tiggomods/vehicles/vipercc.mdl"]=true, ["models/tiggomods/vehicles/NissanSkyline.mdl"]=true,
    ["models/tiggomods/vehicles/lambomurci.mdl"]=true, ["models/tiggomods/vehicles/ram.mdl"]=true,
    ["models/tiggomods/vehicles/lambodiablop.mdl"]=true, ["models/ilcar/ilcar.mdl"]=true,
    ["models/tiggomods/vehicles/porsche911p.mdl"]=true, ["models/tiggomods/vehicles/ferrarif50.mdl"]=true,
    ["models/tiggomods/vehicles/lambodiablo.mdl"]=true, ["models/tiggomods/vehicles/racecarl4d2.mdl"]=true,
    ["models/tiggomods/vehicles/carreragt.mdl"]=true, ["models/tiggomods/vehicles/PaganiZonda.mdl"]=true,
    ["models/tiggomods/vehicles/toyotagt1.mdl"]=true, ["models/tiggomods/vehicles/brera.mdl"]=true,
    ["models/tiggomods/vehicles/lambomurcip.mdl"]=true, ["models/tiggomods/vehicles/porsche911.mdl"]=true,
    ["models/tiggomods/vehicles/vipersrt10.mdl"]=true
}
-- Optional exact local-space overrides. Keys are lower-case model paths.
-- Format: { front={pos=Vector(...),ang=Angle(...)}, rear={...}, scale=number }.
-- Populate these only after measuring the actual mounted plate surfaces in-game.
CAD.Config.PlateModelOffsets = CAD.Config.PlateModelOffsets or {}

local function GCAD_IsPlateVehicle(ent)
    if not IsValid(ent) then return false end
    local class=string.lower(ent:GetClass() or '')
    return ent:IsVehicle() or string.find(class,'vehicle',1,true)~=nil
        or string.find(class,'scar',1,true)~=nil
        or string.find(class,'simfphys',1,true)~=nil
        or string.find(class,'lvs',1,true)~=nil
        or string.find(class,'glide',1,true)~=nil
end
local function GCAD_RefreshPlateEntities()
    GCADPlateEntities={}
    for _,ent in ipairs(ents.GetAll()) do
        if GCAD_IsPlateVehicle(ent) then GCADPlateEntities[#GCADPlateEntities+1]=ent end
    end
end
timer.Create('GCAD_PlateEntityCache',2,0,GCAD_RefreshPlateEntities)
hook.Add('InitPostEntity','GCAD_InitialPlateCache',GCAD_RefreshPlateEntities)

local function GCAD_DrawPlate(plate,pos,ang,scale)
    scale=scale or 0.085
    cam.Start3D2D(pos,ang,scale)
        draw.RoundedBox(3,-160,-50,320,100,Color(12,15,18,255))
        draw.RoundedBox(2,-153,-43,306,86,CAD.Config.PlateBackgroundColor or Color(235,238,230))
        surface.SetDrawColor(25,35,40,255)
        surface.DrawOutlinedRect(-153,-43,306,86,3)
        draw.SimpleText(plate,'DermaLarge',0,-5,CAD.Config.PlateTextColor or Color(10,15,20),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        draw.SimpleText('GCAD  •  REGISTERED','DermaDefaultBold',0,31,Color(55,70,75),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    cam.End3D2D()
end

local function GCAD_FindPlateAttachment(ent,side)
    if not ent.GetAttachments or not ent.GetAttachment then return nil end
    local attachments=ent:GetAttachments() or {}
    local best,bestScore
    for _,attachment in ipairs(attachments) do
        local n=string.lower(tostring(attachment.name or ''))
        if string.find(n,'plate',1,true) or string.find(n,'license',1,true) or string.find(n,'licence',1,true) then
            local score=1
            if side=='front' then
                if string.find(n,'front',1,true) then score=score+10 end
                if string.find(n,'back',1,true) or string.find(n,'rear',1,true) then score=score-8 end
            else
                if string.find(n,'rear',1,true) or string.find(n,'back',1,true) then score=score+10 end
                if string.find(n,'front',1,true) then score=score-8 end
            end
            if not bestScore or score>bestScore then best=attachment.id bestScore=score end
        end
    end
    if not best then return nil end
    local data=ent:GetAttachment(best)
    if not istable(data) or not data.Pos or not data.Ang then return nil end
    return data.Pos,data.Ang
end

local function GCAD_GetPlatePlacement(ent,side)
    local carOverride=ent:GetNW2Bool('GCAD_Plate_'..side..'_Override',false)
    local modelOverride=ent:GetNW2Bool('GCAD_Plate_Model_'..side..'_Override',false)
    local prefix=carOverride and ('GCAD_Plate_'..side..'_') or (modelOverride and ('GCAD_Plate_Model_'..side..'_') or nil)
    if prefix then
        local localPos=ent:GetNW2Vector(prefix..'Pos',vector_origin)
        local localAng=ent:GetNW2Angle(prefix..'Ang',angle_zero)
        local scale=ent:GetNW2Float(prefix..'Scale',0.085)
        return ent:LocalToWorld(localPos),ent:LocalToWorldAngles(localAng),scale
    end
    local model=string.lower(ent:GetModel() or '')
    local override=CAD.Config.PlateModelOffsets and CAD.Config.PlateModelOffsets[model]
    if istable(override) and istable(override[side]) and override[side].pos and override[side].ang then
        return ent:LocalToWorld(override[side].pos),ent:LocalToWorldAngles(override[side].ang),override.scale or 0.085
    end
    -- Some SCars models carry plate-related attachment names. Use the model-authored
    -- transform rather than estimating a position from the vehicle's bounding box.
    local pos,ang=GCAD_FindPlateAttachment(ent,side)
    if pos and ang then return pos,ang,override and override.scale or 0.085 end

    -- Fallback: calculate a separate position from this exact model's local bounds.
    -- SCars model paths are explicitly recognized above so they can receive measured
    -- overrides later without affecting unrelated vehicle systems.
    local mins,maxs=ent:OBBMins(),ent:OBBMaxs()
    local centerY=(mins.y+maxs.y)*0.5
    local length=math.max(1,maxs.x-mins.x)
    local height=math.max(1,maxs.z-mins.z)
    local z=mins.z+height*0.22
    local inset=math.max(0.5,length*0.012)
    local x=side=='front' and (maxs.x-inset) or (mins.x+inset)
    local localPos=Vector(x,centerY,z)
    local localAng=side=='front' and Angle(0,90,90) or Angle(0,-90,90)
    return ent:LocalToWorld(localPos),ent:LocalToWorldAngles(localAng),override and override.scale or 0.085
end

hook.Add('PostDrawTranslucentRenderables','GCAD_PhysicalPlates',function()
    if not CAD.Config.ShowPhysicalPlates then return end
    local eye=EyePos()
    local maxDist=(CAD.Config.PlateRenderDistance or 900)^2
    for i=#GCADPlateEntities,1,-1 do
        local ent=GCADPlateEntities[i]
        if not IsValid(ent) then
            table.remove(GCADPlateEntities,i)
        else
            local plate=ent:GetNW2String('GCAD_Plate','')
            if plate~='' and eye:DistToSqr(ent:WorldSpaceCenter())<maxDist then
                for _,side in ipairs({'front','rear'}) do
                    local pos,ang,scale=GCAD_GetPlatePlacement(ent,side)
                    if pos and ang then GCAD_DrawPlate(plate,pos,ang,scale) end
                end
            end
        end
    end
end)

hook.Add('Think','GCAD_CloseOnExit',function()
    if IsValid(frame) then
        local p=LocalPlayer()
        if IsValid(p) and not game.SinglePlayer() and not p:InVehicle() then close() end
    end
end)
