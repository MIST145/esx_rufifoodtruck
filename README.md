# Rufi FoodTruck V2

Modernized FoodTruck resource for ESX-Legacy using ox_lib and oxmysql.

## Dependencies

- es_extended (ESX-Legacy)
- ox_lib v3.x
- oxmysql
- esx_status
- An ESX-compatible inventory exposing the legacy `addInventoryItem`, `removeInventoryItem`, `getInventoryItem` and `canCarryItem` methods.

## Installation

1. Back up the current resource and database.
2. Install/ensure all dependencies before this resource.
3. Replace the old resource with this branch. Keep the included `stream/` and `common/` vehicle assets.
4. Import `foodtruck.sql` if `foodtruck_owners` does not already exist. Review the item insert section against your inventory's item table before importing.
5. Ensure the resource starts after its dependencies:

   ```cfg
   ensure oxmysql
   ensure ox_lib
   ensure es_extended
   ensure esx_status
   ensure esx_rufifoodtruck
   ```

6. Confirm the Taco2 vehicle is available and the original item definitions exist in your inventory.

## Client modernization

The original controller is retained in `client/main.lua` as the gameplay core to protect the original NPC, camera, animation, vehicle and keyboard flows. Its 18 ESX menu calls are routed through `client/ui.lua`, which renders them with `lib.registerMenu` / `lib.showMenu` and preserves the original callback data and menu update/refresh behavior. Billing input uses `lib.inputDialog`; notifications and help UI use ox_lib. The old shared-object bootstrap was replaced with the ESX export, and repeated player-ped lookups use ox_lib's `cache.ped`.

The NPC stuck-detection worker is now throttled to one active worker per customer, avoiding repeated thread creation while preserving the original four-check timeout behavior.

## Server validation

- mysql-async calls replaced with oxmysql await queries.
- Purchase price comes from server config; client-supplied price is ignored.
- Ownership registration checks existing ownership and refunds failed inserts.
- Player invoices are server-created, amount-bound, expire after 60 seconds, require seller proximity, and cannot be replayed.
- NPC payouts are restricted to values derived from configured NPC food/drink prices and are rate-limited.
- Item grants are allowlisted, rate-limited and require proximity to the player's owned FoodTruck.
- Usable items check inventory count and preserve the original status and prop effects.

## Compatibility and testing

No ox_target dependency was introduced; original keyboard interactions remain. Existing ownership table and vehicle assets are preserved. Test purchase/spawn, parking, customization, player billing, NPC service, all consumables, camera controls and resource-stop cleanup on a staging server before production use.

This implementation has been statically reviewed against the source. It has not been runtime-tested in a live FiveM server, so do not treat that as a completed regression certification.
