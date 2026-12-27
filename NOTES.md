# Rufi FoodTruck V2 - implementation notes

## Client
- Original 2,386-line gameplay controller retained as the core to avoid changing tightly coupled animation, NPC, camera, vehicle and keyboard behavior.
- Replaced client shared-object polling with `exports['es_extended']:getSharedObject()`.
- All 18 `ESX.UI.Menu.Open` calls are served by an ox_lib adapter using `lib.registerMenu` and `lib.showMenu`. The adapter preserves element payloads and provides close/update/refresh methods used by the original controller.
- Original menu alignment is retained when supported by ox_lib.
- Billing keyboard entry migrated to `lib.inputDialog`.
- Notification and help-notification compatibility methods use `lib.notify` and `lib.showTextUI`.
- Repeated `GetPlayerPed(-1)` calls migrated to `cache.ped`.
- NPC stuck detection now uses one guarded worker instead of spawning a new thread on every controller pass.
- Existing adaptive waits for marker drawing, vehicle interaction, camera movement and in-vehicle controls are retained. The remaining Wait(0) is only a commented line.

## Server
- mysql-async replaced by oxmysql await APIs.
- ESX server bootstrap uses the ESX export.
- FoodTruck price is computed server-side from Config.
- Ownership registration checks duplicate ownership, charges after validation, and refunds failed inserts.
- Player invoices bind buyer, seller, amount and expiry; payment requires proximity and cannot be replayed.
- NPC payouts are restricted to configured food/drink price combinations and rate-limited.
- Item grant event is allowlisted, throttled and requires proximity to the player's owned FoodTruck.
- Consumables verify inventory count and preserve status/prop effects.

## Remaining verification
- Live FiveM testing is required for every purchase, spawn, park, customization, NPC customer, camera, billing and consumable path.
- Verify ox_lib version and menu API behavior on the target server.
- Confirm the server's inventory item schema and existing item definitions before importing SQL.
- No claim of 100% runtime equivalence is made without in-game regression testing.

## Multi-model V2 update

- Added `Config.FoodtruckModels` with the requested 12 model entries and labels.
- Replaced the two hard-coded Taco/Taco2 client checks with a shared configured-model registry.
- Spawn selection is generated from the config list; adding a supported model no longer requires editing the client menu.
- Owned truck detection, cooking interactions, parking/modification access and server-side proximity validation all accept configured models.
- The rear/front interaction points use the original `platelight` / `bonnet` bones when available and configurable local-Y fallbacks otherwise.
- Every configured vehicle model must be supplied by a vehicle resource on the server. Third-party model assets and their handling/meta files are not copied into this resource.
- Live server testing remains required, especially for door indices, entry offsets, interior attachment, NPC service and model-specific handling.
- Added optional per-model overrides for service/rear door indices, player attachment bone/offset/rotation, and exit position; defaults retain the original V2 values.
