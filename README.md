# GMod DarkRP CAD

Standalone police CAD addon. Single-player testing is unrestricted: any player can open the CAD on foot or in a vehicle, use dispatch controls, sign in as an active unit, and place `/911` calls. Multiplayer vehicle and job restrictions can be enabled later in the shared config.

## Install
Copy the `lua` folder into `garrysmod/addons/gmod_cad/`. Start a game, enter a vehicle and press `]`.

## Features
- Animated boot/login sequence; `]` toggles CAD.
- Dispatch calls, unit status, personnel and registry lookup.
- `/911` player command creates an emergency CAD call at the caller's server-verified position, with optional details, saved coordinates, a red in-world call marker, dispatch-terminal alert, and a three-second caller confirmation. A 30-second per-player cooldown prevents accidental spam.
- Live updates pushed to every currently open CAD terminal when calls, unit statuses, or active officer registrations change.
- Officer active-duty sign-in with a custom name/callsign, live active-officer roster, and automatic removal when a player disconnects.
- Configurable local keybind in Q menu > Utilities > User > Police CAD.
- Cached physical-plate entity rendering to avoid scanning every entity on every rendered frame.
- Server-side SQLite plate registry.
- Generic vehicle entity support with per-class plate positioning.
- Job restrictions are disabled by default. Dispatcher controls are available to everyone while `RequirePoliceJob` is false.
- Single-player bypasses the vehicle-only access rule so the entire CAD can be tested on foot or in any vehicle; multiplayer can retain vehicle-only access.

## Compatibility
Uses standard GMod vehicle entities and does not require a specific base. It can work with DarkRP vehicles, vanilla jeep/airboat, LVS, simfphys, Glide, SCars and custom scripted vehicles when they expose normal vehicle occupancy. Unusual custom seat/ownership behavior may need an adapter. Configure offsets in `lua/autorun/sh_gmod_cad.lua`.

Generic vehicles have no universal permanent vehicle ID. Fallback identity is SteamID64 + entity class + model; identical vehicles owned by one player share that fallback record unless an adapter provides a stable unique ID. This is documented rather than using transient EntIndex values.

Single-player uses the listen server's SQLite and net messages. The addon is a gameplay CAD, not a real-world dispatch service.

## License plate Tool Gun editor
- Find **GCAD License Plate Editor** in the Tool Gun under Construction.
- Choose Front or Rear and choose **This car only** or **All cars of this model**.
- Aim at the vehicle's actual plate mounting surface and left-click to save that side's placement.
- Individual car placements override the model-wide default. The model-wide setting is shared by every player using that exact model on this server.
- Placements are saved in the server's SQLite database and persist across map changes and server restarts. Each server has its own database and settings.
- In multiplayer, the editor is restricted to admins. Single-player testing is allowed.
- For vehicles that expose a stable framework vehicle ID, per-car offsets remain attached to that vehicle across respawns/restarts. Generic spawned entities do not have a permanent identity in Garry's Mod; their per-car override is tied to that entity registration, so a newly spawned replacement cannot automatically be identified as the same physical car. Use the Model scope when you need a placement that reliably carries over to every future spawn of that model.
