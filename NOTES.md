# V2 implementation notes

- Original client controller and vehicle assets retained unchanged.
- mysql-async replaced by oxmysql await APIs.
- Server ESX shared-object initialization replaced by the ESX export.
- A client compatibility handler remains temporarily for the original client bootstrap. This avoids changing the complete client controller without live regression tests.
- FoodTruck price is computed server-side from Config; client price is ignored.
- Ownership registration checks for an existing owner, charges after checks, and refunds if insertion fails.
- Player invoices are server-issued, expire after 60 seconds, bind buyer/seller/amount, require proximity, and cannot be replayed.
- NPC payouts are restricted to values derived from configured NPCFood/NPCDrink prices and rate-limited.
- Item grant event is allowlisted and throttled. Usable items check inventory count and preserve original status/prop effects.
- No ox_target dependency was introduced; keyboard interactions are retained.
- Runtime regression testing is still required for NPC routes, menus, camera, vehicle spawn/customization, and status effects on the target server.
