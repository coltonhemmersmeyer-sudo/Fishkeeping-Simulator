# Computer Interaction Prototype

## Current chair sequence

1. Press **E** at the chair.
2. The chair slides backward and turns horizontally around the world vertical axis.
3. The player takes a short guided step toward the pulled-out chair.
4. The player turns toward the desk and sits in the Roblox Seat.
5. The first-person camera makes a small lift, landing dip, and settle.
6. The chair returns to its original position and orientation.

The chair pivot rotation was changed to apply yaw around world Y. This should prevent a tilted model pivot from making the chair lean during the turn. Verify the result in Studio; the model's own pivot and part alignment can still affect how it looks.

This is an early movement prototype. The player currently takes a short guided step and then uses Roblox's standard seated pose. A true reach/pull/climb-into-chair animation, plus keyboard and mouse hand poses, will require custom animation assets and is not included yet.

## Files

- `ChairSitTest.server.lua` — server-side chair movement, player approach, seating, pause, and return.
- `ChairCamera.client.lua` — client-side first-person camera movement during the sitting moment.
- `FirstPersonBody.client.lua` — makes the player's body visible in first person while hiding the head.
- `ChairSlideTest.server.lua` — older movement-only test; keep this disabled while using ChairSitTest.

## Install in Roblox Studio

1. In **ServerScriptService**, use the latest contents of `ChairSitTest.server.lua` in the Script that handles the chair interaction.
2. Disable the older `ChairSlideTest` Script so it does not create a second prompt or move the chair at the same time.
3. In **StarterPlayer > StarterPlayerScripts**, create or update a **LocalScript** named `ChairCamera` with the contents of `ChairCamera.client.lua`.
4. In **StarterPlayer > StarterPlayerScripts**, create another **LocalScript** named `FirstPersonBody` with the contents of `FirstPersonBody.client.lua`.
5. Press Play and test the E interaction.

The server script creates the `ChairCameraEvent` RemoteEvent automatically in ReplicatedStorage. You do not need to create it yourself.

## Scene requirements

The workspace should contain `Computer Model Prototype`, with `Chair`, `Table`, and `Interaction point`. The Chair model must contain a Roblox `Seat`.

## Notes

- The body visibility script only changes local transparency. It does not change the character's physical parts or camera controller.
- If another LocalScript also forces body-part transparency, disable that older body-visibility script to avoid conflicts.
- The camera effect preserves the Humanoid's current camera offset while adding the sitting motion.
- GitHub commits do not automatically install scripts into Roblox Studio. Copy each script into the matching Studio location above.
- Test in Studio before treating the interaction as finished.
