# Game Design & Technical Architecture Document: *Aegis of the Starlight*

## 1. Project Overview & Legal Guardrails
* **Title:** *Aegis of the Starlight*
* **Genre:** Real-Time with Pause (RTwP) Newtonian Tactical Space Combat / Bridge Command Simulator
* **Platform & Engine:** PC (Godot 4.x)
* **Scale:** Small squadron skirmishes (2–5 ships) up to massive fleet engagements (50+ ships + LAC swarms).
* **Inspiration:** Honorverse-style military sci-fi ("Age of Sail in space" with Newtonian momentum, directional defenses, light-speed sensor delay, and massive layered missile exchanges).
* **IP & Trademark Guardrails:** 
  * Strictly non-commercial fan-inspired original IP.
  * **Avoid all trademarked proper nouns** (e.g., *Honorverse, Manticore, Honor Harrington, Impeller Wedge, Medusa-class*).
  * Use generic naval/physics terminology instead: *Wall of Battle, Gravity Wedge, Sidewalls, Superdreadnought, Light Attack Craft (LAC), Broadside, Time-on-Target (ToT) Salvo*.

---

## 2. Core Gameplay Loop & Perspective
* **Primary Perspective (The Flagship Bridge):** The player acts as the Admiral/Task Force Commander seated on the flagship's bridge. The primary interface is a central 3D **Holographic Tactical Tank** surrounded by interactive bridge officer stations.
* **Pacing & Time Control:** Real-Time with Pause (RTwP) featuring variable time compression (`1x`, `2x`, `4x`, `10x`) and customizable auto-pause triggers (*Enemy Detected, Salvo Entering PD Range, Sidewall Collapse, Magazine Depleted*).
* **Secondary Perspective (3D Optical / Drone Feed):** Players can toggle a Picture-in-Picture (PiP) window or switch to a fullscreen 3D action camera to watch dramatic moments—such as synchronized missile salvos hitting enemy point defenses or automated close-range energy brawls.

---

## 3. Core Combat & Physics Mechanics

### 3.1 Newtonian Movement & Directional Defenses
* **Momentum & Vector Plotting:** Ships move on a 2D/2.5D ecliptic plane governed by true Newtonian inertia. Changing course requires plotting thrust vectors along the ship's heading.
* **Flip-and-Burn:** Decelerating requires rotating 180 degrees to thrust against current velocity, temporarily exposing the ship's unshielded aft throat.
* **Gravity Wedge & Sidewalls:** 
  * Top and bottom dorsal/ventral arcs are protected by an impenetrable *Gravity Wedge*.
  * Port and starboard **Broadsides** house primary offensive weapons and are protected by regenerative energy *Sidewalls*.
  * Fore and aft **Throats** are completely unshielded weak points.

### 3.2 Light-Speed Sensor Delay ("Ghost" Mechanics)
* **Information Age:** Sensor data travels at the speed of light. Enemy contacts light-minutes away are rendered on the holotank as translucent "Ghost" tracks showing their historical position.
* **Predictive Cones:** The tactical computer projects dotted probability cones showing where enemy ships are estimated to be based on last known acceleration.
* **Sensor Modes:** Ships can run **Passive Sensors** (stealthy, relies on detecting enemy acceleration flares) or **Active Radar** (high-resolution targeting data, but acts as a beacon revealing the ship's exact coordinates).

### 3.3 The Missile Storm & Layered Defense
Combat unfolds across two distinct range bands:
1. **Long-Range Missile Duels:** Ships fire broadsides and deploy external *Missile Pods* to execute **Time-on-Target (ToT)** strikes—staggering launch times and missile acceleration profiles so hundreds of warheads impact simultaneously.
2. **Layered Interception ("Aegis" System):** Incoming salvos must penetrate four defensive layers:
   * **Electronic Warfare (EW):** Jamming and decoy drones spoof targeting sensors.
   * **Counter-Missiles:** Interceptor warheads launched to destroy incoming missiles at medium range.
   * **Point Defense (PD) Clusters:** Automated close-in laser/railgun turrets that shred surviving missiles seconds before impact.
   * **Sidewall Shields:** Energy barriers absorbing residual thermal/kinetic damage before armor/hull damage occurs.
3. **Close-Quarters Energy Brawl:** If fleets close to energy-weapon range, rapid-fire lasers and grasers automatically engage under player-selected **Engagement Doctrines** (*Aggressive, Defensive, Target Propulsion*).

---

## 4. Ship Classes & Force Composition
Force building is governed by two pre-mission limits: **Fleet Points/Tonnage** and **Command & Control (C2) Bandwidth** (encouraging players to group capital ships into coordinated Divisions rather than micromanaging individual hulls).

| Ship Class | Acceleration | Primary Role | Key Mechanics |
| :--- | :--- | :--- | :--- |
| **LAC (Light Attack Craft)** | Extreme | Swarm Striker / Recon | No FTL drive; deployed from carriers. Tiny sensor profile; lethal in packs, fragile vs. PD. |
| **Frigate** | Very High | Scout / Sensor Picket | High-output sensors and EW suites; paints distant targets for capital ship salvos. |
| **Destroyer** | High | Fleet Escort / Flanker | Heavy Counter-Missile loadouts to reinforce fleet defense and hunt LACs/Frigates. |
| **Cruiser (CL / CA)** | Moderate | Raider / Multi-Role | Backbone of small engagements (2–5 ships); balanced missile/energy firepower and agility. |
| **LAC Carrier** | Low | Strike Coordinator | Lightly armored capital hull that launches, refuels, and repairs LAC squadrons behind the line. |
| **Dreadnought (SD)** | Very Low | Line-of-Battle Anchor | Massive armor, triple-redundant sidewalls, huge broadsides. Moves in rigid *Wall of Battle* formations. |

---

## 5. Bridge Crew, Atmosphere & Campaign Progression

### 5.1 Delegated Bridge Commands
Instead of direct RTS unit micromanagement, the player issues intent-based orders to bridge stations:
* **Astrogator (Navigation):** Plots intercepts, gravity-well slingshots, flip-and-burn maneuvers, and ship rolls (to present undamaged sidewalls).
* **Tactical / Weapons:** Calculates ToT missile salvos, coordinates pod launches, and sets close-range engagement doctrines.
* **Electronic Warfare (EW):** Toggles active/passive sensors, deploys ghost-drones, and manages missile telemetry links.
* **Flag Comms (Fleet C2):** Transmits orders to subordinate divisions and LAC wings (subject to light-speed transmission delay).
* **Chief Engineer:** Manages reactor overdrive, heat dissipation, and damage control teams.

### 5.2 Bridge Atmosphere & Crew Progression
* **Dynamic Alert States:** Bridge lighting, blast doors, and audio shift dynamically between *Cruise Condition* (cool blue, calm), *Battle Stations* (dimmed red/amber, glowing holotank), and *Hull Breach* (camera shake, sparks, alarms).
* **Crew Stats & Stress:** Officers gain XP across missions to calculate solutions faster and tighter. Taking heavy fire increases crew stress, temporarily slowing order execution.
* **Flagship Promotion:** Across the campaign, the player transfers their flag from a cramped Destroyer/Cruiser bridge up to a massive Superdreadnought Flag Bridge.

### 5.3 Mission-Based Campaign Structure
* **Mission Archetypes:**
  * *System Infiltration & Recon:* Hyper-translation into an enemy system on silent running to scout defenses using passive sensors.
  * *Orbital Installation Assault:* Navigating planetary gravity wells to strip orbital defenses and capture a station before reinforcements arrive.
  * *Convoy Interception / Fleet Engagement:* Classic *Wall of Battle* clashes.
* **Between-Mission Loop:** Intelligence briefings, fleet/loadout customization, officer commendations/promotions, and unlocking newly researched R&D ship classes and weapons over time.

---

## 6. Technical Architecture (Godot 4.x)

### 6.1 Core Architectural Principles
1. **Decoupled 64-Bit Simulation:** Do **not** use Godot's `RigidBody3D` for space movement. Maintain all positions, velocities, and accelerations as pure 64-bit `Vector2`/`Vector3` math inside a central **`SimulationManager` Autoload** to prevent floating-point jitter across millions of kilometers.
2. **Custom Time Compression:** Do **not** modify `Engine.time_scale` (which breaks UI and bridge audio). Pass a scaled `sim_delta = delta * time_multiplier` into `SimulationManager` while keeping bridge interiors running at `1.0x`.
3. **Snapshot Ring-Buffer for Light Delay:** Every ship records `(timestamp, position, velocity, acceleration)` into a circular buffer every `0.5s` of simulation time. When rendering an enemy at distance $D$ light-seconds away, the holotank queries the buffer at `current_sim_time - D` and extrapolates a predictive cone.

### 6.2 Key Godot 4 Nodes & Data Structures
* **`Resource` Scripts (`ShipData.gd`, `MissileData.gd`, `OfficerData.gd`, `MissionData.gd`):** Modular data containers for defining hulls, warheads, crew perks, and mission triggers in the Inspector.
* **`MultiMeshInstance3D`:** Batch-renders hundreds of active missiles, counter-missiles, and LACs in a single draw call.
* **`SubViewport`:** Renders the scaled-down 3D local combat scene for the bridge's Picture-in-Picture (PiP) optical drone feed.
* **`GPUParticles3D`:** Handles gravity wedge glows, engine flares, and close-range point-defense tracer storms.

### 6.3 Phased Implementation Roadmap
* **Phase 1: Mathematical Sandbox (2D Debug):** Build `SimulationManager`, 64-bit Newtonian vector physics, the Snapshot Ring-Buffer for light delay, and basic Proportional Navigation missile interception using 2D `_draw()` primitives.
* **Phase 2: The Holotank & Bridge Shell:** Block out the 3D flagship bridge, project the 2D/2.5D simulation onto a central holographic shader mesh, implement the Officer Command UI with execution timers, and hook up the `SubViewport` 3D action camera.
* **Phase 3: Ship Classes, Divisions & AI:** Implement `ShipData` resources, formation-keeping logic (*Wall of Battle*), layered EW/PD interception math, and a state-machine Enemy AI capable of handling sensor lag.
