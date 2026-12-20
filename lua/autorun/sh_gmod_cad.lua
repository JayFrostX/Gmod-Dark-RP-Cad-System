GMOD_CAD = GMOD_CAD or {}
GMOD_CAD.Version = '1.0.0'
GMOD_CAD.Config = GMOD_CAD.Config or {}
local C = GMOD_CAD.Config
C.ToggleKey = KEY_RBRACKET
C.RequireVehicle = true
C.AllowAnyVehicle = true
C.AllowedVehicleClasses = {}
C.RequirePoliceJob = false -- leave false for single-player testing
C.PoliceJobs = { Police=true, police=true, SWAT=true, ['Chief of Police']=true }
C.DispatcherJobs = { Police=true, police=true, Dispatch=true, ['Chief of Police']=true }
C.BootDuration = 4.5
C.MaxCallDescription = 240
C.MaxCalls = 100
C.PlatePrefix = 'GC'
C.PlateLength = 6
C.PlateRenderDistance = 900
C.ShowPhysicalPlates = true
C.PlateTextColor = Color(15,20,25)
C.PlateBackgroundColor = Color(225,230,225)
C.PlateOffsets = C.PlateOffsets or {}
C.DefaultPlateOffset = { pos=Vector(0,-42,25), ang=Angle(0,0,90), scale=0.08 }
if SERVER then AddCSLuaFile() AddCSLuaFile('autorun/client/cl_gmod_cad.lua') AddCSLuaFile('weapons/gmod_tool/stools/gcad_plate.lua') end
