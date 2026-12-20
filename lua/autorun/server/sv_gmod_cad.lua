GMOD_CAD = GMOD_CAD or {}
local CAD=GMOD_CAD
util.AddNetworkString('GCAD_Open') util.AddNetworkString('GCAD_BootDone') util.AddNetworkString('GCAD_Data') util.AddNetworkString('GCAD_Action') util.AddNetworkString('GCAD_Notice') util.AddNetworkString('GCAD_Close') util.AddNetworkString('GCAD_911Notice') util.AddNetworkString('GCAD_911Marker') util.AddNetworkString('GCAD_PersonRecord') util.AddNetworkString('GCAD_PlateEdit')
CAD.Calls=CAD.Calls or {} CAD.Units=CAD.Units or {} CAD.ActiveUnits=CAD.ActiveUnits or {} CAD.OpenUsers=CAD.OpenUsers or {} CAD.NextCallID=CAD.NextCallID or 1
local function q(s) return sql.SQLStr(tostring(s or '')) end
-- Garry's Mod provides sql.Query, not sql.QueryRow. Normalize single-row reads.
local function queryRow(statement)
    local rows = sql.Query(statement)
    if istable(rows) then return rows[1] end
    return nil
end
local function clean(s,n) return string.sub(string.Trim(string.gsub(tostring(s or ''),'[%c]',' ')),1,n or 160) end
local function name(p) return IsValid(p) and (p.getDarkRPVar and p:getDarkRPVar('rpname') or p:Nick()) or 'Unknown' end
local function police(p) if not CAD.Config.RequirePoliceJob or not p.getDarkRPVar then return true end return CAD.Config.PoliceJobs[tostring(p:getDarkRPVar('job') or '')]==true end
local function dispatch(p) if not CAD.Config.RequirePoliceJob or not p.getDarkRPVar then return true end return CAD.Config.DispatcherJobs[tostring(p:getDarkRPVar('job') or '')]==true end
local function requiresVehicle() return CAD.Config.RequireVehicle and not game.SinglePlayer() end
local function vehicle(p) local v=IsValid(p) and p:GetVehicle() or nil if IsValid(v) then return v end end
local function allowed(v) return IsValid(v) and (CAD.Config.AllowAnyVehicle or CAD.Config.AllowedVehicleClasses[v:GetClass()]==true) end
if not sql.TableExists('gcad_plates') then sql.Query('CREATE TABLE gcad_plates (identity TEXT PRIMARY KEY, plate TEXT UNIQUE, owner TEXT, owner_name TEXT, class TEXT, model TEXT, created INTEGER)') end
-- One-time registry reset for the model-specific plate system update.
-- The marker prevents existing registrations from being wiped on every restart.
if not sql.TableExists('gcad_meta') then sql.Query('CREATE TABLE gcad_meta (key TEXT PRIMARY KEY, value TEXT)') end
if sql.QueryValue("SELECT value FROM gcad_meta WHERE key='plate_registry_reset_v2'") ~= 'done' then
    sql.Query('DELETE FROM gcad_plates')
    sql.Query("INSERT OR REPLACE INTO gcad_meta (key,value) VALUES ('plate_registry_reset_v2','done')")
    print('[GCAD] Cleared old vehicle plate registrations. Spawn vehicles again to register fresh plates.')
end
if not sql.TableExists('gcad_calls') then sql.Query('CREATE TABLE gcad_calls (id INTEGER PRIMARY KEY, title TEXT, details TEXT, location TEXT, status TEXT, assigned TEXT, created INTEGER, x REAL, y REAL, z REAL)') end
-- Upgrade databases created by earlier addon versions without discarding existing calls.
local callColumns = {}
local columnRows = sql.Query('PRAGMA table_info(gcad_calls)') or {}
for _, column in ipairs(columnRows) do callColumns[column.name] = true end
for _, column in ipairs({'x','y','z'}) do if not callColumns[column] then sql.Query('ALTER TABLE gcad_calls ADD COLUMN '..column..' REAL') end end
if not sql.TableExists('gcad_charges') then sql.Query('CREATE TABLE gcad_charges (id INTEGER PRIMARY KEY AUTOINCREMENT, steamid TEXT, description TEXT, created INTEGER, officer TEXT)') end
if not sql.TableExists('gcad_plate_offsets') then sql.Query('CREATE TABLE gcad_plate_offsets (scope TEXT NOT NULL, target TEXT NOT NULL, side TEXT NOT NULL, x REAL, y REAL, z REAL, pitch REAL, yaw REAL, roll REAL, scale REAL, PRIMARY KEY(scope,target,side))') end
CAD.CallMarkers = CAD.CallMarkers or {} CAD.Last911 = CAD.Last911 or {}
local function plateNew() local chars='ABCDEFGHJKLMNPQRSTUVWXYZ23456789' for a=1,200 do local s=CAD.Config.PlatePrefix or 'GC' for i=1,math.max(3,CAD.Config.PlateLength or 6) do local n=math.random(#chars) s=s..chars:sub(n,n) end if not sql.QueryValue('SELECT plate FROM gcad_plates WHERE plate='..q(s)) then return s end end return 'GC'..util.CRC(tostring(SysTime())) end
local function identity(v,p) local id=v.CADVehicleID or v.VehicleID or v.vehicleID if id then return 'framework:'..tostring(id) end local creation=v:GetCreationID() return 'entity:'..p:SteamID64()..':'..v:EntIndex()..':'..tostring(creation) end
local function plateOffsetRow(scope,target,side)
    return queryRow('SELECT * FROM gcad_plate_offsets WHERE scope='..q(scope)..' AND target='..q(target)..' AND side='..q(side))
end
local function applyPlateOffset(v,scope,target,side)
    local row=plateOffsetRow(scope,target,side)
    if not row then return false end
    local prefix=scope=='car' and 'GCAD_Plate_'..side..'_' or 'GCAD_Plate_Model_'..side..'_'
    v:SetNW2Vector(prefix..'Pos',Vector(tonumber(row.x) or 0,tonumber(row.y) or 0,tonumber(row.z) or 0))
    v:SetNW2Angle(prefix..'Ang',Angle(tonumber(row.pitch) or 0,tonumber(row.yaw) or 0,tonumber(row.roll) or 0))
    v:SetNW2Float(prefix..'Scale',tonumber(row.scale) or 0.085)
    if scope=='car' then v:SetNW2Bool('GCAD_Plate_'..side..'_Override',true)
    else v:SetNW2Bool('GCAD_Plate_Model_'..side..'_Override',true) end
    return true
end
local function loadPlateOffsets(v,key)
    if not IsValid(v) then return end
    local model=string.lower(v:GetModel() or '')
    for _,side in ipairs({'front','rear'}) do
        v:SetNW2Bool('GCAD_Plate_'..side..'_Override',false)
        v:SetNW2Bool('GCAD_Plate_Model_'..side..'_Override',false)
        applyPlateOffset(v,'model',model,side)
        applyPlateOffset(v,'car',key,side)
    end
end
local function isPlateVehicle(v)
    if not IsValid(v) then return false end
    local class=string.lower(v:GetClass() or '')
    return v:IsVehicle() or string.find(class,'vehicle',1,true)~=nil
        or string.find(class,'scar',1,true)~=nil or string.find(class,'simfphys',1,true)~=nil
        or string.find(class,'lvs',1,true)~=nil or string.find(class,'glide',1,true)~=nil
end
function CAD.RegisterVehicle(v,p)
    if not IsValid(v) or not IsValid(p) then return end
    local key=identity(v,p)
    local plate=v:GetNW2String('GCAD_Plate','')
    if plate=='' then plate=plateNew() end
    local ownerName=name(p)
    sql.Query('INSERT OR REPLACE INTO gcad_plates (identity,plate,owner,owner_name,class,model,created) VALUES ('..q(key)..','..q(plate)..','..q(p:SteamID64())..','..q(ownerName)..','..q(v:GetClass())..','..q(v:GetModel())..','..os.time()..')')
    v.GCADPlateIdentity=key
    v:SetNW2String('GCAD_PlateIdentity',key)
    v:SetNW2String('GCAD_Plate',plate)
    v:SetNW2String('GCAD_PlateOwner',ownerName)
    loadPlateOffsets(v,key)
end
local function lookup(plate) return queryRow('SELECT * FROM gcad_plates WHERE plate='..q(string.upper(string.gsub(clean(plate,24),'%s+','')))) end
local function notify(p,s) net.Start('GCAD_Notice') net.WriteString(s) net.Send(p) end
local function send911Marker(target,id,pos,active)
    net.Start('GCAD_911Marker')
    net.WriteUInt(tonumber(id) or 0,16)
    net.WriteFloat(pos.x) net.WriteFloat(pos.y) net.WriteFloat(pos.z)
    net.WriteBool(active~=false)
    if IsValid(target) then net.Send(target) else net.Broadcast() end
end

local function deleteCall(id)
    for i=#CAD.Calls,1,-1 do
        if tonumber(CAD.Calls[i].id)==tonumber(id) then
            local call=CAD.Calls[i]
            if call.x and call.y and call.z then send911Marker(nil,id,Vector(call.x,call.y,call.z),false) end
            table.remove(CAD.Calls,i)
            sql.Query('DELETE FROM gcad_calls WHERE id='..tonumber(id))
            return true
        end
    end
    return false
end
local function sendPersonRecord(requester,term)
    term=string.Trim(tostring(term or ''))
    local target
    for _,candidate in ipairs(player.GetAll()) do
        if string.lower(name(candidate))==string.lower(term) or candidate:SteamID64()==term or candidate:SteamID()==term then target=candidate break end
    end
    if not IsValid(target) then notify(requester,'No online person found. Person model lookup requires the player to be online.') return end
    local sid=target:SteamID64()
    local record={name=name(target),steamid=sid,model=target:GetModel(),online=true,wanted=target.getDarkRPVar and target:getDarkRPVar('wanted') or false,vehicles={},charges={}}
    local rows=sql.Query('SELECT plate,class,model FROM gcad_plates WHERE owner='..q(sid)..' ORDER BY created DESC') or {}
    for _,row in ipairs(rows) do record.vehicles[#record.vehicles+1]={plate=row.plate,class=row.class,model=row.model} end
    local charges=sql.Query('SELECT description,created,officer FROM gcad_charges WHERE steamid='..q(sid)..' ORDER BY created DESC') or {}
    for _,row in ipairs(charges) do record.charges[#record.charges+1]={description=row.description,date=os.date('%Y-%m-%d %H:%M',tonumber(row.created) or os.time()),officer=row.officer} end
    if record.wanted then
        local reason=target.getDarkRPVar and target:getDarkRPVar('wantedReason')
        if isstring(reason) and reason~='' then table.insert(record.charges,1,{description='CURRENT WANTED REASON: '..reason,date='ACTIVE'}) end
    end
    net.Start('GCAD_PersonRecord') net.WriteTable(record) net.Send(requester)
end
local function sendData(p) if not IsValid(p) then return end local people={} for _,x in ipairs(player.GetAll()) do people[#people+1]={name=name(x),steamid=x:SteamID64(),wanted=x.getDarkRPVar and x:getDarkRPVar('wanted') or false,unitStatus=CAD.Units[x:SteamID64()] or 'AVAILABLE'} end net.Start('GCAD_Data') local active={} for sid,u in pairs(CAD.ActiveUnits) do active[#active+1]={steamid=sid,name=u.name,status=u.status or 'AVAILABLE'} end net.WriteTable({calls=CAD.Calls,people=people,activeUnits=active,unitStatus=CAD.Units[p:SteamID64()] or 'AVAILABLE',identity=name(p),activeName=(CAD.ActiveUnits[p:SteamID64()] or {}).name or name(p),isActive=CAD.ActiveUnits[p:SteamID64()]~=nil,isDispatcher=dispatch(p)}) net.Send(p) end
local function broadcastData() for p in pairs(CAD.OpenUsers) do if IsValid(p) then sendData(p) else CAD.OpenUsers[p]=nil end end end
-- Periodic safety refresh keeps open CAD terminals current even if an event update is missed.
timer.Create('GCAD_LiveRefresh',2,0,function() broadcastData() end)
local function open(p) if not police(p) then return end local v=vehicle(p) if requiresVehicle() and not allowed(v) then notify(p,'Enter an approved vehicle to access CAD.') return end if IsValid(v) then CAD.RegisterVehicle(v,p) end net.Start('GCAD_Open') net.WriteString(name(p)) net.Send(p) end
net.Receive('GCAD_Action',function(_,p) if not IsValid(p) or not police(p) then return end local a=net.ReadString() if a=='request_open' then open(p) return end if requiresVehicle() and not allowed(vehicle(p)) then return end
if a=='officer_active' then local officerName=clean(net.ReadString(),48) if officerName=='' then officerName=name(p) end CAD.ActiveUnits[p:SteamID64()]={name=officerName,status=CAD.Units[p:SteamID64()] or 'AVAILABLE'} notify(p,'You are now marked ACTIVE as '..officerName..'.') broadcastData()
elseif a=='officer_off' then CAD.ActiveUnits[p:SteamID64()]=nil notify(p,'You are now marked OFF DUTY.') broadcastData()
elseif a=='unit_status' then local s=clean(net.ReadString(),24) if not ({AVAILABLE=true,ENROUTE=true,ONSCENE=true,BUSY=true,OFF_DUTY=true})[s] then return end CAD.Units[p:SteamID64()]=s if CAD.ActiveUnits[p:SteamID64()] then CAD.ActiveUnits[p:SteamID64()].status=s end notify(p,'Unit status: '..s) broadcastData()
elseif a=='new_call' then if not dispatch(p) then notify(p,'Dispatcher permissions required.') return end local t=clean(net.ReadString(),80) local d=clean(net.ReadString(),CAD.Config.MaxCallDescription) local l=clean(net.ReadString(),100) if t=='' then return end local c={id=CAD.NextCallID,title=t,details=d,location=l,status='OPEN',assigned='UNASSIGNED',created=os.time()} CAD.NextCallID=CAD.NextCallID+1 CAD.Calls[#CAD.Calls+1]=c sql.Query('INSERT INTO gcad_calls (id,title,details,location,status,assigned,created) VALUES ('..c.id..','..q(t)..','..q(d)..','..q(l)..',\'OPEN\',\'UNASSIGNED\','..os.time()..')') broadcastData()
elseif a=='delete_call' then local id=net.ReadUInt(16) if deleteCall(id) then notify(p,'Call #'..id..' deleted.') broadcastData() else notify(p,'Call not found.') end
elseif a=='add_charge' then local term=clean(net.ReadString(),80) local description=clean(net.ReadString(),180) if term=='' or description=='' then notify(p,'Enter a person and charge description.') return end local target for _,candidate in ipairs(player.GetAll()) do if string.lower(name(candidate))==string.lower(term) or candidate:SteamID64()==term or candidate:SteamID()==term then target=candidate break end end if not IsValid(target) then notify(p,'Person must be online to add a charge.') return end sql.Query('INSERT INTO gcad_charges (steamid,description,created,officer) VALUES ('..q(target:SteamID64())..','..q(description)..','..os.time()..','..q(name(p))..')') notify(p,'Charge added to '..name(target)..'\'s record.') sendPersonRecord(p,term)
elseif a=='call_status' then local id=net.ReadUInt(16) local s=clean(net.ReadString(),20) if not ({OPEN=true,ENROUTE=true,ONSCENE=true,CLOSED=true})[s] then return end for _,c in ipairs(CAD.Calls) do if c.id==id then c.status=s sql.Query('UPDATE gcad_calls SET status='..q(s)..' WHERE id='..id) if s=='CLOSED' and c.x and c.y and c.z then send911Marker(nil,id,Vector(c.x,c.y,c.z),false) end break end end broadcastData()
elseif a=='lookup_plate' then local r=lookup(net.ReadString()) if r then notify(p,'PLATE '..r.plate..' | '..r.owner_name..' | '..r.class..' | '..r.model) else notify(p,'Plate not found.') end
elseif a=='lookup_person' then local term=clean(net.ReadString(),80) sendPersonRecord(p,term) end end)
net.Receive('GCAD_BootDone',function(_,p) if not IsValid(p) or not police(p) then return end if requiresVehicle() and not allowed(vehicle(p)) then notify(p,'Vehicle access lost.') return end CAD.OpenUsers[p]=true sendData(p) end)
net.Receive('GCAD_Close',function(_,p) CAD.OpenUsers[p]=nil end)
hook.Add('PlayerDisconnected','GCAD_RemoveOpenUser',function(p) CAD.OpenUsers[p]=nil CAD.ActiveUnits[p:SteamID64()]=nil CAD.Units[p:SteamID64()]=nil broadcastData() end)
local function registerSpawnedVehicle(p,v)
    if not IsValid(p) or not IsValid(v) then return end
    timer.Simple(0,function()
        if IsValid(p) and IsValid(v) then CAD.RegisterVehicle(v,p) end
    end)
end
-- Sandbox's Q menu uses PlayerSpawnedVehicle for vehicle scripts and PlayerSpawnedSENT
-- for scripted entities; SCars commonly arrives through the latter.
hook.Add('PlayerSpawnedVehicle','GCAD_RegisterSpawnedVehicle',registerSpawnedVehicle)
hook.Add('PlayerSpawnedSENT','GCAD_RegisterSpawnedSENT',function(p,ent)
    if not IsValid(ent) then return end
    local class=string.lower(ent:GetClass() or '')
    local scriptedVehicle=ent.IsVehicle==true or ent.Vehicle==true or ent.IsScar==true
        or string.find(class,'vehicle',1,true)~=nil
        or string.find(class,'scar',1,true)~=nil
        or string.find(class,'simfphys',1,true)~=nil
        or string.find(class,'lvs',1,true)~=nil
        or string.find(class,'glide',1,true)~=nil
    if scriptedVehicle then registerSpawnedVehicle(p,ent) end
end)

-- /911 creates a dispatch call at the caller's exact server-side world position.
hook.Add('PlayerSay','GCAD_911Command',function(p,message)
    local text = string.Trim(tostring(message or ''))
    local description = string.Trim(string.sub(text,5))
    if string.lower(text) ~= '/911' and string.lower(string.sub(text,1,5)) ~= '/911 ' then return end
    if not IsValid(p) then return '' end
    local now = CurTime()
    if (CAD.Last911[p:SteamID64()] or 0) > now then notify(p,'Please wait before placing another 911 call.') return '' end
    CAD.Last911[p:SteamID64()] = now + 30
    local pos = p:GetPos()
    local coords = string.format('X %.0f, Y %.0f, Z %.0f',pos.x,pos.y,pos.z)
    local details = description ~= '' and clean(description,CAD.Config.MaxCallDescription) or 'No additional details provided.'
    local caller = clean(name(p),48)
    local id = CAD.NextCallID
    local call = {id=id,title='911 EMERGENCY CALL',details='Caller: '..caller..' | '..details,location=coords,status='OPEN',assigned='UNASSIGNED',x=pos.x,y=pos.y,z=pos.z,caller=caller,created=os.time()}
    CAD.NextCallID = CAD.NextCallID + 1
    CAD.Calls[#CAD.Calls+1] = call
    CAD.CallMarkers[id] = {pos=pos,created=now}
    send911Marker(nil,id,pos,true)
    sql.Query('INSERT INTO gcad_calls (id,title,details,location,status,assigned,created,x,y,z) VALUES ('..id..','..q(call.title)..','..q(call.details)..','..q(coords)..',\'OPEN\',\'UNASSIGNED\','..os.time()..','..pos.x..','..pos.y..','..pos.z..')')
    net.Start('GCAD_911Notice') net.WriteUInt(id,16) net.Send(p)
    for officer in pairs(CAD.OpenUsers) do if IsValid(officer) and officer ~= p then notify(officer,'NEW 911 CALL #'..id..' - '..caller) end end
    broadcastData()
    return ''
end)


-- Server-authoritative Tool Gun plate editor. The stool calls this directly on the
-- server so the saved transform is exactly the transform used by the renderer.
function CAD.SavePlateOffset(p,ent,side,scope,pos,ang,scale)
    if not IsValid(p) or (not game.SinglePlayer() and not p:IsAdmin()) then return false end
    if not isPlateVehicle(ent) or (side~='front' and side~='rear') then return false end
    if not isvector(pos) or not isangle(ang) then return false end
    local model=string.lower(ent:GetModel() or '')
    if model=='' then return false end
    local target
    if scope=='model' then
        target=model
    elseif scope=='car' then
        target=ent:GetNW2String('GCAD_PlateIdentity','')
        if target=='' then
            CAD.RegisterVehicle(ent,p)
            target=ent:GetNW2String('GCAD_PlateIdentity','')
        end
    else
        return false
    end
    if target=='' then return false end
    scale=math.Clamp(tonumber(scale) or 0.085,0.025,0.2)
    local statement='INSERT OR REPLACE INTO gcad_plate_offsets (scope,target,side,x,y,z,pitch,yaw,roll,scale) VALUES ('..
        q(scope)..','..q(target)..','..q(side)..','..
        tonumber(pos.x)..','..tonumber(pos.y)..','..tonumber(pos.z)..','..
        tonumber(ang.p)..','..tonumber(ang.y)..','..tonumber(ang.r)..','..scale..')'
    local result=sql.Query(statement)
    if result==false then
        notify(p,'Could not save plate placement: '..tostring(sql.LastError() or 'SQLite error'))
        return false
    end
    -- Apply both persisted scopes immediately; per-car remains higher priority.
    loadPlateOffsets(ent,ent:GetNW2String('GCAD_PlateIdentity',''))
    notify(p,string.upper(side)..' plate position updated and saved for '..(scope=='model' and 'every vehicle of this model on this server.' or 'this vehicle on this server.'))
    return true
end

-- Retain the network entry point for compatibility with older copies of the stool.
net.Receive('GCAD_PlateEdit',function(_,p)
    local ent=net.ReadEntity()
    local side=net.ReadString()
    local scope=net.ReadString()
    local pos=net.ReadVector()
    local ang=net.ReadAngle()
    local scale=net.ReadFloat()
    CAD.SavePlateOffset(p,ent,side,scope,pos,ang,scale)
end)

-- Physical plate rendering is clientside; the server only assigns replicated plate IDs.

hook.Add('PlayerInitialSpawn','GCAD_Send911Markers',function(p)
    timer.Simple(3,function()
        if not IsValid(p) then return end
        for _,call in ipairs(CAD.Calls) do
            if call.status~='CLOSED' and call.x and call.y and call.z and call.created and (os.time()-tonumber(call.created))<600 then
                send911Marker(p,call.id,Vector(call.x,call.y,call.z),true)
            end
        end
    end)
end)
local function expireOldCalls()
    local cutoff=os.time()-600
    local expired={}
    for i=#CAD.Calls,1,-1 do
        local call=CAD.Calls[i]
        if (tonumber(call.created) or os.time())<=cutoff then expired[#expired+1]=tonumber(call.id) end
    end
    for _,id in ipairs(expired) do deleteCall(id) end
    if #expired>0 then broadcastData() end
end
timer.Create('GCAD_CallExpiration',30,0,expireOldCalls)

hook.Add('Initialize','GCAD_ClearCallsOnMapStart',function()
    CAD.Calls={}
    CAD.CallMarkers={}
    CAD.NextCallID=1
    sql.Query('DELETE FROM gcad_calls')
end)


concommand.Add('cad_addcall',function(p) if IsValid(p) and not p:IsAdmin() then return end local c={id=CAD.NextCallID,title='TEST CALL',details='Single-player test',location='Test location',status='OPEN',assigned='UNASSIGNED',created=os.time()} CAD.NextCallID=CAD.NextCallID+1 CAD.Calls[#CAD.Calls+1]=c sql.Query('INSERT INTO gcad_calls (id,title,details,location,status,assigned,created) VALUES ('..c.id..',\'TEST CALL\',\'Single-player test\',\'Test location\',\'OPEN\',\'UNASSIGNED\','..os.time()..')') end)
concommand.Add('cad_resetcalls',function(p) if IsValid(p) and not p:IsAdmin() then return end CAD.Calls={} CAD.NextCallID=1 sql.Query('DELETE FROM gcad_calls') end)
concommand.Add('cad_plate',function(p,_,args) if IsValid(p) and not p:IsAdmin() then return end local r=lookup(table.concat(args,' ')) if r then print('[GCAD] '..r.plate..' owner='..r.owner_name..' class='..r.class) else print('[GCAD] Plate not found') end end)
