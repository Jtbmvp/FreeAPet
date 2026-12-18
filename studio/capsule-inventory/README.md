# Capsules in the inventory (2026-12-18)

Special capsules (data.capsuleStock: Traveler's Shop purchases, NPC gifts) now show in the Inventory panel
(All / Capsules tabs) with the capsule's own 3D model as icon (ViewportFrame) and live counts.
InventoryService mirrors every count to read-only player attributes `Capsule_<id>` (`Capsule_PetCapsule` = basic);
DesignHud repaints the open inventory when one changes. Any future capsule picker should read the same attributes.

`core_patch.json` = the exact edits (`rep` old -> new) applied in Studio to InventoryService, InventoryPanel and
DesignHud (these files are not mirrored in src/ in their current Studio version).
