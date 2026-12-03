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
