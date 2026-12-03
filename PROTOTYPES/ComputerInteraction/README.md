# Computer Interaction Prototype

## Current chair sequence

1. Press **E** at the chair.
2. The chair slides backward while turning slightly right.
3. The character sits.
4. The camera makes a small, smooth dip as the character sits.
5. The character stays seated briefly.
6. The chair slides back under the desk and straightens.

## Files

- `ChairSitTest.server.lua` — server-side chair movement, seating, pause, and optional sound.
- `ChairCamera.client.lua` — client-side camera movement during the sitting moment.
- `ChairSlideTest.server.lua` — older movement-only test; keep this disabled while using ChairSitTest.

## Install in Roblox Studio

1. In **ServerScriptService**, replace the contents of the existing `ChairSitTest` Script with the latest `ChairSitTest.server.lua` from this folder.
2. Make sure the old `ChairSlideTest` Script is disabled.
3. In **StarterPlayer > StarterPlayerScripts**, create a **LocalScript** named `ChairCamera`.
4. Paste the contents of `ChairCamera.client.lua` into that LocalScript.
5. Press Play and test the E interaction.

The server script creates the `ChairCameraEvent` RemoteEvent automatically in ReplicatedStorage. You do not need to create it yourself.

## Optional sitting thump

The sound object is created automatically under the chair's Seat. In `ChairSitTest.server.lua`, find:

```lua
local SIT_THUMP_SOUND_ID = ""
```

Paste a permitted Roblox audio asset ID between the quotation marks to enable the sound. It is intentionally blank until a suitable quiet thump sound is selected.

## Scene requirements

The workspace should contain `Computer Model Prototype`, with `Chair`, `Table`, and `Interaction point`. The Chair model must contain a Roblox `Seat`.

## Notes

- The camera effect is deliberately subtle. Roblox's normal camera continues following the seated character; the LocalScript adds a brief dip and settles back to the normal camera offset.
- GitHub commits do not automatically install scripts into Roblox Studio. Copy each script into the matching Studio location above.
- Test in Studio before treating the interaction as finished.
