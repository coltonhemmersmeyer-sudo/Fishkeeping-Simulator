# Project Information — Fishkeeping Simulator

This document consolidates the creator's stated concept and requirements. Unspecified mechanics remain undecided; do not silently invent them.

## Core concept
- Small-map, single-player, PC-focused Roblox fishkeeping life simulator.
- First-person perspective with a full visible body and realistic/natural animation style.
- Cozy, relaxed atmosphere; hands-on interactions are central.
- Avoid unnecessary waiting. Money should be reasonably easy to earn.

## Opening and saves
- Intro screen and Play option.
- Save slots, restart option, and a reliable backup-save arrangement.
- On entering the apartment, allow about 10 seconds to look around before a small tutorial notification appears: “Click (Button) to continue”.
- Do not immediately force the player into tasks.

## Starter apartment
- Intentionally small apartment: bedroom with computer, kitchen connected to the exit door.
- Calm, cozy appearance.
- First 5-gallon aquarium sits beside the computer on the desk.
- Player can open the exit door, walk a short distance outside, and collect deliveries. Exterior scope can remain limited.

## Character and physical interactions
- Full body visible in first person; realistic/natural movement.
- Desired interactions include reaching for and pushing doors open, doors closing behind the player, handling packages and tools, using hammer and nails to build aquarium stands, pulling out a chair, sitting, and scooting toward the desk.
- Computer-use camera moves closer but still shows hands on keyboard and mouse.
- Mouse hand follows mouse movement; other hand animates while typing.
- Creator is a beginner at animation and needs step-by-step guidance and approachable methods.

## Computer and in-game websites
The computer is a central gameplay hub. Do not simply place a giant interface in front of the camera; the goal is to make the interface appear on the physical monitor.

### Apps
- Settings app returns to the game menu.
- Fictionally named search-engine-like app (not Google).
- YouTube-like video app.

### Shopping website
- Amazon-like store for aquariums, stands, equipment, food, water chemicals, and fishkeeping supplies.
- Prices should feel realistic; example: a 20-gallon aquarium costs about $150.
- Small side advertisements are important world-building details. Example: a fishbowl advertisement, intentionally depicting a poor fishkeeping choice because bowls can lead to water-quality problems such as ammonia buildup. Other ads may show products such as a 20-gallon aquarium.
- Preserve these incidental website details.

### Video website
- Search for videos such as “5gal tank tutorial”.
- Creator will make the videos and content.
- Video page includes likes, view counts (example: 243 views), around 10 comments, and recommended videos in the lower-right.
- Recommended videos are decorative and cannot be opened.
- Roblox video hosting/playback feasibility needs investigation; do not assume arbitrary external embedding works.

## First aquarium setup sequence
1. Order the first 5-gallon aquarium online; it sits on the desk.
2. About 20 seconds after purchase, package appears at the apartment door.
3. Player opens door, steps a short distance outside, grabs package with an animation, carries it inside, sets it down, and opens it.
4. Player realizes they do not know how to assemble an aquarium.
5. Search the video app for and watch a “5gal tank tutorial”.
6. After watching, receive an assembly checklist.
7. Physically assemble aquarium on desk.
8. Buy equipment and water-treatment supplies from the fish store website.
9. Fill aquarium from kitchen sink using a carryable 2-gallon bucket. The player picks it up with both hands, fills it under the faucet, carries it while the water sloshes, and pours it into the aquarium with a visible stream and splashes. A 5-gallon starter aquarium takes up to three trips.
10. Simplify chemical dosing for gameplay: approximately one capful. This is a game abstraction, not real-world dosing advice.
11. Decorate aquarium with remaining money.
12. Obtain first fish, a betta, either by visiting the small physical fish store or pre-ordering online.
13. Bring fish home and introduce it to aquarium.

## Fish store
- Small, pleasant physical fish store for seeing fish and supplies in person.
- Fish acquisition options: visit store or pre-order online.
- First fish is a betta.
- Further inventory and detailed mechanics are not yet specified.

## Progression: content creation
- After setting up first aquarium, player has very little money.
- Find a cheap/old camera in a desk drawer.
- Film fish and create a customizable video channel.
- Uploads generate views, subscribers, and income over time.
- Performance factors include camera quality, video length, aquarium size, and fish/content filmed.
- A 5-gallon aquarium is expected to attract fewer viewers than a large, attractive aquarium; fishbowl content should perform especially poorly.
- Channel income funds larger aquariums and better equipment.
- Avoid long forced waits.

## Aquarium progression
Creator-described examples and milestones:
- 5-gallon: first betta.
- 10-gallon: possible tetra school and expansion.
- 20-gallon: favorite milestone; first goldfish may become available.
- 50-gallon: major expansion after renovation.
- 200-gallon: described as largest regular aquarium in one explanation.
- 250-gallon: later described as maxed-out/endgame aquarium milestone.
- Larger tanks allow larger decorations and more ambitious layouts.
- Exact progression, catalog, and compatibility rules remain to be finalized.

## Maintenance and fish health
- Fish have a hidden health/water-quality-related meter.
- Poor water quality gradually harms fish.
- Player can buy ammonia tests or a simplified “dirty water” meter.
- Testing indicates when a water change is needed.
- Water changes reuse physical collection and pouring interactions, but require less water than initial fill.
- Maintenance should be understandable and engaging, not punishing.
- Creator values real-world fishkeeping accuracy. Clearly distinguish game simplifications from actual care guidance.

## Multiple aquariums and automation
- Multiple tanks eventually require care.
- Around the 20-gallon stage, player may already be caring for three tanks.
- Automatic feeders reduce repetitive feeding.
- Alternatively, players can sell tanks and responsibly rehome/sell their fish.
- Fish should not simply be discarded when a tank is sold.

## Apartment renovation
- Player eventually runs out of room.
- Find renovation service online.
- Renovation is expensive, but game includes eight coupons.
- Example final cost: about $250.
- Renovation enables a 50-gallon aquarium and further growth.
- Creator's example at this stage: around 10,000 subscribers and stronger income.

## Fan mail and breeding
- At higher channel popularity, player may receive fan mail.
- Example gift: a Ranchu fancy goldfish.
- Player can film an unboxing and introduction video.
- Breeding becomes available later; example requirement is owning two 50-gallon tanks.
- Ranchu/fancy goldfish breeding is a likely focus because fancy goldfish are expensive.
- Genetics, fry care, and exact unlock requirements remain unspecified.

## Endgame
- 250-gallon aquarium is a major maxed-out aquarium milestone.
- Player can continue by purchasing a house, allowing more aquariums and dedicated tutorial/video filming spaces.
- Eventually purchase an outdoor fishpond.
- Pond purchase triggers cinematic cutscene and 100% completion badge.
- Player can continue freely or consider the game completed.

## Design priorities
- Cozy apartment, satisfying physical interactions, believable equipment/prices, custom websites, and creator-made videos.
- Small map with meaningful spaces rather than a huge world.
- Single-player; no multiplayer systems currently planned.
- Preserve creator details and ask before inventing major mechanics.

## Current prototype: computer interaction

### Existing Studio setup reported by creator
A model/folder named “Computer Model Prototype” contains Chair, Computer (with Computer Monitor 1), Mouse, Table/desk, PC Part/tower, keyboard, plus two added positioning parts: InteractionPoint and SeatPosition.

Chair inspection:
- Chair contains ThumbnailCamera, Seat, and Part.
- Inside Part are a mesh and a Weld.
- Weld properties: Part0 = Part, Part1 = Seat, Enabled = true.
- Creator reports Seat is not anchored and Part is anchored.
- The anchored welded Part effectively anchors the assembly. Movement should account for this and move the whole chair model as a unit (for example, model pivot operations), not tween only the Seat.
- Do not change anchoring or weld settings without inspecting the full model and explaining why.

### Prototype goals
1. Player approaches chair.
2. E interaction prompt appears.
3. Chair moves backward smoothly as a complete model.
4. Character turns and sits naturally.
5. Chair moves forward toward desk.
6. Camera smoothly transitions to seated first-person position.
7. Full-body first-person view remains visible where practical.
8. Hands rest on keyboard and mouse.
9. Mouse input moves mouse hand; typing animates keyboard hand.
10. Later, physical monitor displays custom computer interface.

### Implementation constraints
- Creator is a beginner; give explicit, step-by-step Roblox Studio instructions.
- Provide complete scripts and exact script locations.
- Test each small feature before proceeding.
- Keep systems modular and reusable.
- Do not assume imported model part names, PrimaryPart, rig type, dimensions, or monitor screen geometry. Ask for screenshots/details when needed.
- Do not claim code has been placed in Studio just because it is committed to GitHub. GitHub stores source; creator must import/place scripts in Roblox Studio unless a verified deployment workflow exists.


## Current prototype: bucket water interaction

- The selected water container is a reusable 2-gallon bucket, not a cup.
- The bucket is generated from Parts at runtime and is carried with two R15 hand IK targets.
- Filling begins at a marked sink faucet and gradually raises the bucket's water amount.
- Walking and turning tilt and gently oscillate the water surface; it settles when the player stops.
- Pouring into an aquarium raises that aquarium's water amount and displays a translucent water volume plus small splash droplets.
- Each aquarium needs an invisible `WaterFillZone` marker inside its glass. The kitchen needs `WaterBucketSpawn` and `SinkFaucet` markers.
- The prototype scripts and Studio setup are documented in `PROTOTYPES/WaterInteraction/README.md`.
- This is a first visual/gameplay approximation, not full physical fluid simulation. Studio testing and visual adjustment remain outstanding.
