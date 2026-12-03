# Computer Interaction Prototype

## Current chair sequence

1. Press **E** at the chair.
2. The chair slides backward and turns horizontally around the world vertical axis.
3. The player takes a short guided step toward the pulled-out chair.
4. The player turns toward the desk and sits in the Roblox Seat.
5. The first-person controller adds a small lift, landing dip, and settle to its own camera.
6. The chair returns to its original position and orientation.

The chair pivot rotation applies yaw around world Y. Verify the result in Studio; the model's own pivot and part alignment can still affect how it looks.

This is an early movement prototype. The player currently takes a short guided step and then uses Roblox's standard seated pose. A true reach/pull/climb-into-chair animation, plus keyboard and mouse hand poses, will require custom animation assets and is not included yet.

## Files

- `ChairSitTest.server.lua` — server-side chair movement, player approach, seating, pause, and return.
- `FirstPersonController.client.lua` — first-person camera, visible body, mouse controls, and the chair sitting camera effect.
- `ChairCamera.client.lua` — older standalone camera effect; **do not run it with FirstPersonController**, because the new controller already handles the effect.
- `FirstPersonBody.client.lua` — older standalone body-visibility script; **do not run it with FirstPersonController**, because the new controller already handles body visibility.
- `ChairSlideTest.server.lua` — older movement-only test; keep this disabled while using ChairSitTest.

## Install in Roblox Studio

1. In **ServerScriptService**, use the latest contents of `ChairSitTest.server.lua` in the Script that handles the chair interaction.
2. Disable the older `ChairSlideTest` Script so it does not create a second prompt or move the chair at the same time.
3. In **StarterPlayer > StarterPlayerScripts**, create a **LocalScript** named `FirstPersonController` and paste in `FirstPersonController.client.lua`.
4. Disable the older standalone `ChairCamera` and `FirstPersonBody` LocalScripts if you previously added them.
5. Press Play and test the E interaction.

The server script creates the `ChairCameraEvent` RemoteEvent automatically in ReplicatedStorage. You do not need to create it yourself.

## Scene requirements

The workspace should contain `Computer Model Prototype`, with `Chair`, `Table`, and `Interaction point`. The Chair model must contain a Roblox `Seat`.

## Notes

- The combined first-person controller makes the body visible while hiding the head, controls the camera, and receives the chair-sitting event.
- Do not run two scripts that both control the first-person camera.
- GitHub commits do not automatically install scripts into Roblox Studio. Copy each script into the matching Studio location above.
- Test in Studio before treating the interaction as finished.
