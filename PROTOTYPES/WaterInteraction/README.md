# Bucket Water Interaction Prototype

This prototype adds a carryable 2-gallon bucket, sink filling, walk slosh, and aquarium filling.

## What it does

- The server automatically builds a simple open bucket at the bucket spawn marker.
- Press **E** to pick it up. The client poses both R15 hands around the handle.
- Carry it to the sink and press **E** at the faucet. The bucket's visible water level rises over about four seconds. No artificial beam or stream is drawn.
- The water surface reacts to acceleration and direction changes, with a damped overshoot when starting, stopping, or turning. At steady walking speed it should settle instead of staying tilted behind the bucket.
- Carry the bucket to an aquarium and press **E** at its water-fill area. The bucket tilts, droplets splash, and the tank water level rises. No artificial beam or stream is drawn.
- The bucket holds 2 gallons. A 5-gallon tank can be filled over three trips, with the last trip only partly needed.
- Press **Q** to set the bucket down. The on-screen hint shows this while the bucket is carried.

Tank water amounts are stored as the aquarium Model attributes `WaterGallons` and `TankCapacityGallons`. The default tank capacity is 5 gallons. The water-level visual scales to the invisible fill marker.

## Install scripts

1. In **ServerScriptService**, create a normal **Script** named `BucketWaterSystem`. Replace its contents with `BucketWaterSystem.server.lua`.
2. In **StarterPlayer > StarterPlayerScripts**, create a **LocalScript** named `BucketWater`. Replace its contents with `BucketWater.client.lua`.
3. Keep both scripts enabled. Do not replace or rename `PackageCarry`, `PackageDelivery`, or the computer scripts.

## Add three invisible markers in Studio

The scripts cannot guess the exact locations or internal dimensions of the sink and aquarium in your map. Add these small marker parts:

### 1. Bucket spawn

- Add a Part in **Workspace** named `WaterBucketSpawn`.
- Place it beside the kitchen sink, where an empty bucket should sit.
- Set **Anchored = true**, **CanCollide = false**, **Transparency = 1**.
- Its rotation determines the bucket's initial facing direction.

### 2. Faucet outlet

- Add a Part in **Workspace** named `SinkFaucet`.
- Place its center at the point where water should come out of the faucet.
- Set **Anchored = true**, **CanCollide = false**, **Transparency = 1**.
- The fill prompt attaches to this marker; the prototype does not draw a faucet stream.

### 3. Aquarium fill area

- Open the `5GallonFishTank` Model in **ServerStorage**.
- Add a Part inside the tank Model named `WaterFillZone`.
- Position it inside the glass, at the bottom of the tank.
- Set its X and Z size to the usable inside footprint of the tank. Set its Y size to the maximum water depth.
- Set **Anchored = true**, **CanCollide = false**, **Transparency = 1**.
- Keep the marker inside the tank Model so it is cloned along with the aquarium when the package is unboxed.

When another aquarium is added later, give its Model its own `WaterFillZone`. The server will find it and create a separate water level and pour prompt. Models default to a 5-gallon capacity; change the Model attribute `TankCapacityGallons` for other sizes.

## First test

1. Press Play.
2. Pick up the bucket beside the sink using **E**.
3. Stand close to the faucet marker and press **E** to fill it.
4. Walk around and watch the water surface move.
5. Walk to the aquarium and press **E** at the tank.
6. Watch the tank fill and the bucket empty.
7. Press **Q** to set the empty bucket down, then pick it up again for the next trip.

## Prototype limits

- This is a first gameplay prototype, not a full fluid simulation. The water surface uses a tilted/oscillating visual, not simulated liquid particles.
- The tank water is a translucent volume inside the marker. Aquarium glass, substrate, decorations, and refraction may need visual tuning in Studio.
- The bucket and tank amounts are server-owned. The local script only animates the player's hands and the bucket's water surface.
- The bucket model is generated from Parts at runtime, so no imported bucket asset is required.
- This has not yet been tested in Roblox Studio. GitHub commits do not install scripts or marker parts into the Studio place automatically.


## Betta fish prototype

The Fish Store and Betta delivery use the existing tank `WaterFillZone` marker. Add the `BettaFishSystem` server Script from this folder to ServerScriptService. The script adds a release prompt to the delivered bag and creates a basic Betta model that swims inside the nearest aquarium with at least 12% water. It clamps the fish to the current water volume as the tank fills.
