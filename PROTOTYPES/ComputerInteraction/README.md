# Computer Interaction Prototype

## Goal
Build the first reusable interaction sequence for the desk chair:
1. Approach the chair.
2. Press E.
3. Chair moves backward as one complete assembly.
4. Character turns and sits.
5. Chair moves forward.
6. Camera transitions to a seated view.

## Current status
Scene inspection is in progress. No movement script is committed yet because the chair's model pivot, orientation, and exact marker hierarchy have not been confirmed. These details affect safe movement; guessing could move the chair in the wrong direction or separate imported components.

## Expected scene objects
The creator reports a model named “Computer Model Prototype” with:
- Chair
- Computer
- Mouse
- Table/desk
- PC Part
- keyboard
- InteractionPoint (invisible positioning Part)
- SeatPosition (invisible positioning Part)

The chair contains a Seat and a mesh Part joined by an enabled Weld. The mesh Part is anchored and the Seat is not, so the welded assembly is effectively anchored.

## Implementation notes
- Move the complete chair model with its model pivot, not only the Seat.
- Do not change imported welds or Anchored properties without inspecting them first.
- Use a server-side interaction for authoritative world movement.
- Use a client-side camera controller for smooth camera transitions.
- Keep animation and camera logic separate from the chair movement logic.
- Test each phase independently before adding the next.

## Next information needed
Please provide a screenshot of Explorer showing the complete contents of “Computer Model Prototype”, including InteractionPoint and SeatPosition, and a Studio viewport screenshot showing which way the chair faces relative to the desk. Also confirm whether the avatar is R15 (the default modern Roblox avatar rig).
