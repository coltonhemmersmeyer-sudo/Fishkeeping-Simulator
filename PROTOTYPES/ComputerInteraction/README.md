# Computer Interaction Prototype

## Current chair sequence

1. Press **E** at the chair.
2. Both R15 hands reach toward opposite sides of the chair backrest.
3. The hand targets follow the chair while it slides backward and turns slightly.
4. Both hands release.
5. The character walks forward toward the seat.
6. Roblox seats the character. Only after `Seat.Occupant` confirms the player is seated does the server fire the sitting camera/thud event.
7. The chair returns to its original position and orientation.

Use `ChairSlideTest.server.lua` for this sequence. The older `ChairSitTest.server.lua` is not required; leave it disabled. The hand interaction uses R15 IK to pose both arms and follow the chair, not a physics-based grip.

## Files

- `ChairSlideTest.server.lua` — active chair interaction: two-hand R15 IK, chair pull, walk-in approach, seating, and correctly timed sitting event.
- `ChairSitTest.server.lua` — older alternate prototype; leave disabled.
- `FirstPersonController.client.lua` — first-person camera, visible body, mouse controls, and sitting camera effect.
- `ChairCamera.client.lua` — older standalone camera effect; do not run it with FirstPersonController.
- `FirstPersonBody.client.lua` — older standalone body-visibility script; do not run it with FirstPersonController.

## Install in Roblox Studio

1. In **ServerScriptService**, replace the contents of your existing `ChairSlideTest` Script with the latest `ChairSlideTest.server.lua` from GitHub.
2. Keep `ChairSitTest` disabled if it exists. Do not create a new ChairSitTest.
3. In **StarterPlayer > StarterPlayerScripts**, keep the `FirstPersonController` LocalScript enabled.
4. Disable the older standalone `ChairCamera` and `FirstPersonBody` LocalScripts if you previously added them.
5. Press Play and test the E interaction.

The server script creates `ChairCameraEvent` automatically in ReplicatedStorage. The sitting event is fired only after Roblox confirms that the player's Humanoid is the Seat occupant.

## Scene requirements

The workspace should contain `Computer Model Prototype`, with `Chair`, `Table`, and `Interaction point`. The Chair model must contain a Roblox `Seat` and a BasePart named `Part` holding the chair mesh. The player character must be R15.

## Notes

- The combined first-person controller makes the body visible while hiding the head, controls the camera, and receives the sitting event.
- Do not run two scripts that both control the first-person camera or two scripts that both move the chair.
- GitHub commits do not automatically install scripts into Roblox Studio. Copy each script into the matching Studio location.
- Test in Studio before treating the interaction as finished.


## Package delivery system

### Required scene objects

- `Workspace > DeliveryBox` — a Model template containing the delivery box and at least one BasePart.
- `Workspace > PackageSpawn` — an invisible anchored BasePart outside the apartment's front door.
- `Workspace > PackageStand` — an anchored BasePart where the package is placed.
- `ServerStorage > FishBowl` — the FishBowl Model revealed by a bowl order.
- `ServerStorage > 5GallonFishTank` — the 5GallonFishTank Model revealed by a tank order.

The server moves the `DeliveryBox` template into `ServerStorage > DeliveryTemplates` when the game starts, then clones it for each delivery.

### Install

1. Put `PackageDelivery.server.lua` in **ServerScriptService** as a normal Script named `PackageDelivery`.
2. Put `PackageCarry.client.lua` in **StarterPlayer > StarterPlayerScripts** as a LocalScript named `PackageCarry`.
3. Replace the existing `ComputerDisplay.client.lua` in **StarterPlayer > StarterPlayerScripts** with the updated version from this folder.
4. Keep the two aquarium product Models in **ServerStorage**, with the exact names above.
5. Make sure `PackageSpawn` and `PackageStand` are anchored Parts. Set PackageSpawn Transparency to 1 and CanCollide to false.
6. Test in Play mode: purchase a tank or bowl in Shop, hold E at the delivered box, carry it to the stand, hold E to place it, then hold E again to unbox.

Purchases and delivery ownership are validated on the server. The prototype wallet starts at $100 per player and resets when the player leaves; persistent saving is not included yet.
