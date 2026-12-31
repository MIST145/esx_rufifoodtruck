# V3 implementation notes

## Per-model vehicle props
- The in-game editor now includes **Vehicle props** for each FoodTruck model.
- Add up to `Config.Editor.MaxVehicleProps` props, preview them together, edit their relative position and rotation, or remove them.
- Positioning controls: arrows move on X/Y, PageUp/PageDown adjust Z, Q/E rotate Z, R/F rotate X, Z/C rotate Y, SHIFT enables fine movement, TAB switches target/camera mode, SPACE toggles the vehicle doors, ENTER confirms and BACKSPACE cancels.
- Props are created and attached to the selected vehicle when selling starts, before the seller is attached inside.
- On normal exit, props are deleted after the player has been teleported outside. They are also cleaned up on aborted selling and resource stop.
- Set `Config.Editor.VehiclePropsEnabled = false` to disable this feature.

## Category progress and stock props
- Category settings now use ox_lib `lib.progressBar` or `lib.progressCircle`.
- Configure progress type, text, duration, circle position, cancellation, dead-state behavior and movement/combat restrictions.
- Configure up to `Config.Editor.MaxStockProps` props for the category. Each prop has a model, ped bone, position and rotation.
- Existing category animation dictionaries/clips remain supported and are passed to ox_lib's progress animation settings. If no custom animation is configured, the category's existing scenario is used.

## Per-item preparation and serving positions
- Each item can inherit category preparation, use its own progress/animation/props, or inherit category progress/animation while overriding stock props.
- Each item has separate preview positions for the normal menu and NPC serving menu.
- NPC serving preview starts from one of the four configured NPC counter positions and can be adjusted independently.
- Existing item recipes, prices, effects, inventory rewards, NPC order accounting and billing remain in place.

## Configuration and compatibility
- New editor settings: `Config.Editor.VehiclePropsEnabled`, `Config.Editor.MaxVehicleProps` and `Config.Editor.MaxStockProps`.
- No new dependencies or SQL changes.
- Existing `positions.json` and `categories.json` remain compatible. Older categories without progress settings use their existing duration and scenario as defaults.
- Existing ESX-Legacy, ox_lib, ox_target, oxmysql and esx_status integration remains unchanged.

## Installation and testing
- Replace the existing resource with this branch archive, keeping the resource folder name and existing SQL installation.
- Restart the resource after updating.
- Test each configured vehicle model with multiple attached props, normal exit, aborted selling and resource restart.
- Test progress bar and circle, category props, custom item preparation, stock overrides and both item preview positions.
