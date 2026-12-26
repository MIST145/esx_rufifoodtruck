# Rufi FoodTruck V2

## Dependencies
- es_extended (ESX-Legacy)
- ox_lib
- oxmysql
- esx_status
- ESX-compatible inventory exposing the legacy inventory methods

## Installation
1. Back up the current resource and database.
2. Replace the resource with this version; retain the stream/ and common/ assets.
3. Import foodtruck.sql if the foodtruck_owners table does not already exist. Check existing item names before importing.
4. Start dependencies before the resource:
   ensure oxmysql
   ensure ox_lib
   ensure es_extended
   ensure esx_status
   ensure esx_rufifoodtruck
5. Ensure the taco2 vehicle is available to the server and players.

## Compatibility
The original client controller and Taco2 assets are retained unchanged to avoid silently changing gameplay, camera controls, animations, NPC routing, menus, or customization. client/compat.lua supplies the legacy shared-object event expected by the original client while the server uses the ESX export.

The server replaces mysql-async with oxmysql and validates invoices, purchase price, ownership registration, usable items, and NPC payout values. The original ESX menu and keyboard interaction layer remains in place for compatibility in this migration pass.
