# V3 implementation notes

## Editor positioning controls
- Press **TAB** while positioning a seller ped or prop to switch between **Target** and **Camera** mode.
- In Target mode, the existing arrows, PageUp/PageDown and Q/E controls move or rotate the selected preview.
- In Camera mode, those same controls adjust the editor camera without changing the selected preview.
- Press **SPACE** to open or close all six vehicle doors temporarily. Door state is restored to closed when positioning ends or the editor closes.

## Seller camera
- The seller camera captures its origin when activated and remains anchored to that location while the player moves.
- Use the mouse wheel to zoom, LEFT/RIGHT to rotate, and UP/DOWN to adjust camera height.
- Exiting camera mode destroys the scripted camera and restores the normal on-screen help text.

## Compatibility
No new dependencies were added. Existing ESX-Legacy, ox_lib, ox_target and oxmysql integration remains unchanged.
