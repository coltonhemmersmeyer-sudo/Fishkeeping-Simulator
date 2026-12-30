# Development Log

## Initial project setup
- Created repository for Fishkeeping Simulator.
- Added the main project README.
- Added PROJECT_INFO.md consolidating the creator's design brief and current prototype observations.

## Current milestone: computer interaction prototype
Status: planning / scene inspection.

### Confirmed from creator
- Prototype model currently named “Computer Model Prototype”.
- It contains Chair, Computer, Mouse, Table/desk, PC Part/tower, keyboard, InteractionPoint, and SeatPosition.
- Chair has ThumbnailCamera, Seat, and Part; Part contains a mesh and Weld.
- Weld connects Part (Part0) to Seat (Part1), and is enabled.
- Seat is unanchored; Part is anchored. Treat the welded assembly as anchored.
- Desired first interaction: approach chair, press E, pull chair back, sit, scoot forward, transition camera.

### Next inspection needed
Before writing a movement script, confirm:
- Exact Explorer names and nesting of InteractionPoint and SeatPosition.
- Whether the chair model pivot is sensibly located.
- Which direction is backward relative to the chair's orientation.
- Whether the character uses the default Roblox R15 rig.
- Whether the chair's built-in Seat currently seats the player as expected.

No Studio assets or scripts have been modified by this repository commit. GitHub stores source files; scripts still need to be placed into Roblox Studio and tested.

## New milestone: bucket water interaction prototype
Status: scripts committed; Studio scene markers and testing still required.

### Implemented in GitHub
- Added `PROTOTYPES/WaterInteraction/BucketWaterSystem.server.lua`.
- Added `PROTOTYPES/WaterInteraction/BucketWater.client.lua`.
- Added `PROTOTYPES/WaterInteraction/README.md` with exact install and marker setup.
- The server generates a 2-gallon bucket, handles pickup/drop, gradual faucet filling, aquarium pouring, tank gallon attributes, water visuals, and splash droplets.
- The client handles two-hand R15 IK and a water surface that tilts/oscillates with player movement.
- Updated the first aquarium setup sequence in `PROJECT_INFO.md` to use the selected 2-gallon bucket.

### Required Roblox Studio scene setup
- Add `Workspace > WaterBucketSpawn` beside the sink.
- Add `Workspace > SinkFaucet` at the faucet outlet.
- Add `ServerStorage > 5GallonFishTank > WaterFillZone` inside the tank, sized to its internal footprint and maximum water depth.
- Add the server Script to ServerScriptService and the client LocalScript to StarterPlayerScripts, as described in the WaterInteraction README.

### Not yet verified
- The scripts have not been run in Roblox Studio.
- Marker placement and water visibility through the actual tank glass need testing.
- Bucket grip positions and carry height may need adjustment to match the current R15 avatar.

### Follow-up polish: water visuals and carry controls
- Removed the stylized Beam stream from both faucet filling and tank pouring. Filling is shown by the water level rising in the bucket; pouring is shown by the bucket tilt, tank water level, and splash droplets.
- Increased the local bucket-water surface response so the water tilts more promptly with the carried bucket instead of visibly trailing behind it.
- Added a matching bottom-screen set-down hint while carrying the digital camera.
- Standardized the camera's set-down input to **Q**, matching the bucket.
- Updated the WaterInteraction and ComputerInteraction READMEs.
- These changes are committed to GitHub; they still need an in-Studio test.

### Follow-up polish: remove trailing water motion
- Changed bucket slosh from a constant walking-speed tilt to acceleration-based inertia.
- The water surface now responds to starts, stops, and direction changes, then uses a damped spring to settle instead of continuously leaning behind the bucket.
- Updated the WaterInteraction README.
- The change is committed to GitHub but still needs in-Studio verification with the actual character and bucket setup.
