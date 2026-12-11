# Inventory, Crafting, and Mission Progress UI Revision

- Inventory panels in Stages 1, 2, and 3 now use visual item cards with the existing project item textures.
- The inventory shows quantities for Copper Wire, Alloy Parts, Static Patch, Energy Cell, Medkit, and Compatible Fuse, plus persistent crafted-tool readiness. Stage-specific access-card / installed-fuse / lever progress is shown where relevant.
- Stage 2 Supply Terminal now uses output-item icons beside Craft / Exchange actions. Existing recipe costs and GameState validation remain unchanged. Buttons remain disabled until the required material amounts are available.
- Stage 2 scan feedback now displays a temporary visual result banner with the compatible/incompatible fuse texture and repair-inventory result. The scanned Fuse world sprite continues to change to its scanned texture.
- Stage 2 Fuse socket prompts now adapt to scan completion and Compatible Fuse availability.
- Stage 1, Stage 2, and Stage 3 now display persistent mission progress on the HUD. Stage 2 progress includes tools, electric hazard status, scan count, compatible count, and installed sockets. Stage 3 progress includes scanner and ordered lever progress / next expected action.

No puzzle order, recipe costs, energy costs, fuse distribution, pickup counts, or ending requirements were changed.
