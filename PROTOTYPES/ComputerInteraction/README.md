# Computer Interaction Prototype

## Current chair sequence

1. Press **E** at the chair.
2. The chair slides backward while turning slightly right.
3. The player takes a short step toward the pulled-out chair.
4. The player turns toward the desk and sits in the Roblox Seat.
5. The first-person camera makes a small lift, landing dip, and settle.
6. The chair slides back under the desk and straightens.

This is an early movement prototype. The player currently takes a short guided step and then uses Roblox's standard seated pose. A true crawl/climb-into-chair animation will require a custom animation asset and is not included yet.

## Files

- `ChairSitTest.server.lua` — server-side chair movement, player approach, seating, pause, and return.
- `ChairCamera.client.lua` — client-side first-person camera movement during the sitting moment.
- `ChairSlideTest.server.lua` — older movement-only test; keep this disabled while using ChairSitTest.

## Install in Roblox Studio

1. In **ServerScriptService**, use the latest contents of `ChairSitTest.server.lua` in the Script that handles the chair interaction.
2. Make sure the older `ChairSlideTest` Script is disabled so it does not create a second prompt or move the chair at the same time.
3. In **StarterPlayer > StarterPlayerScripts**, create or update a **LocalScript** named `ChairCamera` with the contents of `ChairCamera.client.lua`.
4. Press Play and test the E interaction.

The server script creates the `ChairCameraEvent` RemoteEvent automatically in ReplicatedStorage. You do not need to create it yourself.

## Scene requirements

The workspace should contain `Computer Model Prototype`, with `Chair`, `Table`, and `Interaction point`. The Chair model must contain a Roblox `Seat`.

## Notes

- The camera effect preserves the Humanoid's current camera offset while adding the sitting motion.
- GitHub commits do not automatically install scripts into Roblox Studio. Copy each script into the matching Studio location above.
- Test in Studio before treating the interaction as finished.
