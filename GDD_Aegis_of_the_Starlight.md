# Game Design & Technical Architecture Document: *Aegis of the Starlight*

## 1. Project Overview & Legal Guardrails
* **Title:** *Aegis of the Starlight*
* **Genre:** Real-Time with Pause (RTwP) Newtonian Tactical Space Combat / Bridge Command Simulator
* **Platform & Engine:** PC (Godot 4.8)
* **Scale:** Small squadron skirmishes (2–5 ships) up to massive fleet engagements (50+ ships + LAC swarms).
* **Inspiration:** Honorverse-style military sci-fi ("Age of Sail in space" with Newtonian momentum, directional defenses, light-speed sensor delay, and massive layered missile exchanges).
* **IP & Trademark Guardrails:** 
  * Strictly non-commercial fan-inspired original IP.
  * **Avoid all trademarked proper nouns** (e.g., *Honorverse, Manticore, Honor Harrington, Impeller Wedge, Medusa-class*).
  * Use generic naval/physics terminology instead: *Wall of Battle, Gravity Wedge, Sidewalls, Superdreadnought, Light Attack Craft (LAC), Broadside, Time-on-Target (ToT) Salvo*.
* **Core Factions:**
  * **The Republic Navy (RANS):** Sleek naval steel-grey / cyan stealth-wedge warships with dorsal hull insignia and shark-mouth escort destroyers.
  * **The Vaelor Hegemony (VHCS):** An aggressive conglomerate of star systems ruled by a strict military dictatorship; dark charcoal-gunmetal and weathered crimson split-prow raiders operating without transponders.
  * **The Republic of Alcyone (RANS):** Agile, high-tech maritime republic (Player Faction); sleek naval steel-grey / cyan stealth-wedge warships with dorsal hull insignia and shark-mouth escort destroyers.
  * **The Vaelor Hegemony (VHN):** Expansionist industrial dictatorship (Primary Enemy); dark charcoal-gunmetal and weathered crimson split-prow raiders operating without transponders.
  * **Caledon (CSDF), United Star Federation (USFN), Talos Confederacy (TDF) & Ashari Syndicate:** Neutral hyper-junction powers, frontier buffer states, and lawless privateer cartels shaping the wider sector campaign (see §4.4).

---

## 2. Core Gameplay Loop & Perspective
* **Primary Perspective (The Flagship Bridge):** The player acts as the Admiral/Task Force Commander seated on the flagship's bridge. The primary interface is a central **Holographic Tactical Tank** surrounded by interactive bridge officer stations (`ASTROGATOR`, `TACTICAL`, `EW`, `FLAG COMMS`, `ENGINEERING`).
* **Pacing & Time Control:** Real-Time with Pause (RTwP) featuring variable time compression (`1x`, `4x`, `10x`, `20x`, `50x`), customizable auto-pause triggers (*Salvo Warning*), automatic **`1x` combat slowdown** during active 3D battle sequences and imminent counter-missile intercepts (`<= 6s` before collision), and `60x` fast-forward warp for uncontested Hyper-Out escapes or post-combat orbital insertion.
* **Secondary Perspective (Standalone 3D Optical / Drone Feed):** A separate draggable OS `Window` (`cinematic_action_window.gd`) designed for a second monitor (toggleable via `3D CAM: ON/OFF`). An automated cinema director focuses on the highest-priority live action across isolated deep-space optical sectors (ensuring distant enemies are never unrealistically visible by eye across light-minutes), with **4 choreographed non-repeating camera variants per scene**, HDR ACES bloom, a procedural deep-space nebula skybox, velocity speed-streaks, launch-flash lighting, and distance-attenuated 3D camera shake. A standalone showcase harness (`scenes/cinematic_showcase.tscn`) allows instant `F6` previewing of all live 3D combat sequences.

---

## 3. Core Combat & Physics Mechanics

### 3.1 Newtonian Movement, Admiral Astrogation & Directional Defenses
* **Momentum & Vector Plotting:** Ships move on a 2D/2.5D ecliptic plane governed by true 64-bit Newtonian inertia (`Vector2` / `PackedFloat64Array`).
* **Admiral-Level Astrogator Intercept Plotting:** Rather than micromanaging manual thrust vectors, hovering any hostile contact on the Holotank opens a **2.8× Tactical Zoom Magnifier Inset** displaying the enemy's light-delayed probable courses alongside 3 matching curved Newtonian intercept plots with live ETA:
  * **OPT 1 — Oblique Broadside Intercept (Recommended):** Curved approach keeping sidewalls angled and broadsides unmasked (`+10%` lateral PD evasion).
  * **OPT 2 — High-G Direct Intercept:** Fastest closure into close-range energy weapons; exposes the unshielded fore throat during initial sprint.
  * **OPT 3 — Defensive Stand-Off:** Holds lateral distance to bleed hostile missile drive fuel and maximize counter-missile intercept windows.
  * **Always-Available *Hyper Out* Escape:** Plots an escape course to the system Hyper-Limit; automatically warps at `60x` if the enemy cannot intercept, or plays out in normal tactical time if contested.
  * **Orbital Insertion (`Plot Orbit: Caledon Prime`):** Unlocks once hostile capital threats are neutralized to deliver the diplomatic envoy into parking orbit.
* **Gravity Wedge, Sidewalls & Ship Roll:** 
  * Top and bottom dorsal/ventral arcs are protected by an impenetrable *Gravity Wedge*.
  * Port and starboard **Broadsides** house primary offensive weapons and are protected by directional *Sidewalls* (invisible in vacuum until shimmering on impact). Players can order a **`180°` Ship Roll** (`30s`) to present their undamaged opposite sidewall.
  * Fore and aft **Throats** are unshielded weak points.

### 3.2 Light-Speed Sensor Delay ("Ghost" Mechanics)
* **Information Age:** Sensor data travels at the speed of light. Enemy contacts light-minutes away are rendered on the Holotank as translucent "Ghost" tracks showing their historical position, strictly preventing spoilers before delayed emissions arrive.
* **Predictive Cones & Probable Courses:** The tactical computer projects probability envelopes and light-delayed probable enemy trajectories inside the 2.8× Zoom Inset.
* **Sensor Modes:** Ships run **Passive Sensors** (stealthy, relies on enemy drive flares) or **Active Radar** (boosts track quality, improves friendly CM/broadside accuracy, and degrades hostile counter-missile intercept rates, at the cost of exposing task group emissions to enemy counter-EW after light delay).

### 3.3 The Missile Storm, Rule-Based Fire Control & Layered Defense
Combat unfolds across two distinct range bands:
1. **Target-Driven, Rule-Based Tactical Console:** Clicking any hostile contact or inbound missile salvo on the Holotank locks yellow-amber **Target Lock Brackets (`[ ]` + `LOCK` / `CM LOCK`)** and automatically opens `TACTICAL`. Available weapon systems appear as scannable **Action Cards** with live `0–100%` readiness bars (driven by range, reload state, magazine count, and transmission status).
2. **Smart PN-Guided Missiles & Two-Way Counter-Missile Defense:**
   * Enemy anti-ship missiles use proportional-navigation guidance with finite drive fuel (allowing evasive maneuvers to bleed fuel endurance).
   * **Friendly Layered Defense ("Aegis" System):**
     * **Electronic Warfare (EW):** Jamming and decoy mitigation.
     * **Counter-Missiles (*RANS Spitfire*):** High-G proportional-navigation interceptors launched to shred inbound waves mid-space.
     * **Point Defense (PD) Railguns:** Articulated twin-barrel railgun turrets firing hypervelocity micro-filament tracer storms that shatter surviving missiles into tumbling casing fragments.
     * **Sidewall Shields:** Absorb residual warhead impacts before hull armor takes damage.
   * **Hostile Layered Defense (Vaelor Hegemony):** Enemy battlecruisers carry **2 counter-missile salvos** (*Talon Cluster* interceptors) that actively launch to intercept incoming Republic broadsides mid-space (`52%` base intercept chance, reduced to `38%` under Republic Active Sensors), backed by their own slewing PD railgun turrets.
3. **Close-Quarters Energy Brawl (`<= 1.5 lm`):** When fleets close inside `1.5` light-minutes, both *RANS Warspite* and surviving Vaelor battlecruisers open fire with automated close-range laser/graser broadsides (draining presented sidewalls before carving into hull armor).

### 3.4 Enemy Morale, Hailing & Marine Boarding
* **Commander Personality & Morale AI:** Hostile battlecruisers roll a commander personality (*Aggressive*, *Cautious*, or *Fanatical*) that governs whether damaged ships fight to destruction, **Hyper Out**, or **Surrender**.
* **Light-Speed Hailing (`FLAG COMMS`):** Players can hail unidentified contacts (subject to full light-speed round-trip time); raiders either transmit cryptic taunts without revealing their origin or maintain radio silence.
* **Marine Boarding & Intelligence Capture:** When an enemy battlecruiser surrenders, `FLAG COMMS` unlocks **`DISPATCH MARINE BOARDING SHUTTLE`**, launching the *Valkyrie*-class assault cutter *RANS Talon-1* to hard-dock on the surrendered cruiser's port airlock in 3D, capturing its nav-cores to unmask **The Vaelor Hegemony**, granting a **`+10%` EW Track Quality** bonus against them, and unlocking the campaign follow-up branch ***Operation Starfall***.

---

## 4. Ship Classes, Factions & Force Composition
Force building is governed by two pre-mission limits: **Fleet Points/Tonnage** and **Command & Control (C2) Bandwidth** (encouraging players to group capital ships into coordinated Divisions rather than micromanaging individual hulls).

### 4.1 Ship Classes

| Ship Class | Acceleration | Primary Role | Key Mechanics |
| :--- | :--- | :--- | :--- |
| **LAC (Light Attack Craft)** | Extreme | Swarm Striker / Recon | No FTL drive; deployed from carriers. Tiny sensor profile; lethal in packs, fragile vs. PD. |
| **Frigate** | Very High | Scout / Sensor Picket | High-output sensors and EW suites; paints distant targets for capital ship salvos. |
| **Destroyer (DD)** | High | Fleet Escort / Flanker | Heavy Counter-Missile loadouts (*Spitfire*) and escort PD screen bonus (`+35%` PD); agile striker (*Gallant*). |
| **Light Cruiser / Battlecruiser (CL / BC)** | Moderate | Flagship / Raider Anchor | Backbone of small engagements (2–5 ships); heavy anti-ship broadsides, counter-missile bays, and close-range energy batteries. |
| **Assault Cutter / Boarding Shuttle** | High | Marine Insertion | Twin-boom armored pinnace (*Valkyrie*-class) that docks with surrendered hulls to extract intelligence. |
| **LAC Carrier** | Low | Strike Coordinator | Lightly armored capital hull that launches, refuels, and repairs LAC squadrons behind the line. |
| **Dreadnought (SD)** | Very Low | Line-of-Battle Anchor | Massive armor, triple-redundant sidewalls, huge broadsides. Moves in rigid *Wall of Battle* formations. |

### 4.2 Strategic Faction Architecture (`FactionData.gd`)
Each major faction in the tactical campaign is defined by **six core strategic stats** stored in a modular Godot `FactionData.gd` `Resource`. Every strategic stat translates directly into a visible tactical consequence on the Holotank—creating asymmetric fleet matchups (such as an industrial powerhouse fielding massive missile pod salvos vs. a lean, high-tech navy leveraging superior EW and multi-drive missiles) rather than abstract grand-strategy spreadsheet numbers.

| Faction Stat | Campaign Control | Tactical Impact on the Holotank |
| :--- | :--- | :--- |
| **Industrial Capacity** *(Shipyards & Slipways)* | Maximum fleet tonnage available, ship replacement rate after losses, and drydock repair speed for battle-damaged hulls. | Determines whether a faction fields Dreadnought *Walls of Battle* or relies on economical Cruiser/LAC swarms. |
| **Economic Output** *(Munitions & Logistics)* | Budget for consumable ordnance (external Missile Pods, counter-missiles, EW decoys) and refit costs. | High-economy factions unleash massive Time-on-Target (ToT) pod salvos; cash-strapped factions conserve missiles and force close-range energy brawls. |
| **Military R&D Tier** *(Tech Level)* | Unlocks advanced ship classes, multi-stage missile drives, longer range bands, and stronger sidewall/gravity-wedge generators. | Dictates standoff range—a `+1` R&D advantage lets one side launch strikes from outside the enemy's effective counter-range. |
| **Sensor & EW Doctrine** *(C4ISR)* | Sensor resolution, stealth/ghost-drone effectiveness, and C2 Bandwidth (how many ships/LACs can be coordinated without penalty). | Shrinks enemy predictive ghost cones, improves missile penetration through jamming, and expands fleet command limits. |
| **Naval Tradition & Crew Quality** | Starting Officer XP, damage-control speed, and resistance to Crew Stress under fire. | Experienced navies execute flip-and-burn and ToT salvo orders faster and hold formation when sidewalls collapse. |
| **Political Will / War Support** | Victory-point thresholds, willingness to accept casualties, and access to emergency fleet reserves. | Controls AI morale and retreat thresholds—low-will factions break off or hyper out when a capital ship is crippled, while fanatical regimes fight to the hull. |

### 4.3 Story-Tree Stat Modifiers & Asymmetric Arms Race
To keep narrative branches tactically meaningful without breaking campaign balance, each faction stat is computed as **`Base Value + Story Modifiers`**:
* **Military Victories & Defeats:** Losing a major shipyard system reduces **Industrial Capacity** for 3–5 missions, forcing that faction to field older reserve hulls until slipways are rebuilt.
* **Intelligence & Tech Capture:** Succeeding in a *System Infiltration & Recon* mission or boarding a surrendered warship (such as capturing Vaelor Hegemony nav-cores in Mission 01 to unlock *Operation Starfall*) boosts **Sensor & EW Doctrine** or unlocks enemy missile technology early.
* **Diplomatic & Political Branches:** Securing a trade treaty boosts **Economic Output** (more external Missile Pods per mission), while pushing an aggressive offensive doctrine raises **Political Will** at the cost of **Crew Quality** (rushed academy graduations).
* **Asymmetric Tech Spikes (The Naval Arms Race):** Rather than linear `+5%` stat inflation, story milestones trigger doctrinal paradigm shifts—such as one faction debuting external *Missile Pods* or *LAC Carriers*, temporarily skewing **Military R&D** until the opposing navy adapts.

### 4.4 Faction Roster, Strategic Stat Matrix & Sector Star Map

| Faction | Navy Prefix | Alignment & Role | Industry | Economy | R&D Tier | Sensor/EW | Crew Quality | Political Will |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Republic of Alcyone** | `RANS` | Player Faction *(Agile, high-tech maritime republic)* | 5 | 7 | 8 | 8 | 8 | 6 |
| **Vaelor Hegemony** | `VHN` | Primary Enemy *(Expansionist industrial dictatorship)* | 9 | 7 | 5 | 4 | 5 | 8 |
| **Caledon** | `CSDF` | Strategic Neutral / Key Ally *(Wealthy hyper-junction fortress)* | 4 | 8 | 7 | 8 | 7 | 7 |
| **United Star Federation** | `USFN` | Galactic Superpower *(Ancient UN-style core federation; neutral)* | 10 | 10 | 8 | 6 | 5 | 3 |
| **Talos Confederacy** | `TDF` | Contested Buffer Zone *(Fractious league of frontier worlds)* | 3 | 5 | 4 | 5 | 4 | 3 |
| **Ashari Syndicate** | `Privateers` | Lawless Wildcard *(Mercenary cartel & black-market raiders)* | 3 | 6* | 5* | 6* | 6* | 4* |

*\*Indicative starting values for Ashari Syndicate (pending final balancing).*

#### Featured Superpower: The United Star Federation (`USFN`)
* **Government:** Ancient, sprawling Core-World Federation & Interstellar Assembly (Earth and the Old Core Worlds).
* **Doctrine & Role:** The undisputed economic and numerical titan of human space. All sides respect the sheer mass of the **United Star Federation Navy (USFN)**—whose Frontier Patrol Fleets enforce treaty neutrality and keep major hyper-junctions open to trade. However, the Federation is politically sluggish (**Political Will: 3**) and complacent (**Crew Quality: 5**), preferring diplomacy and economic sanctions over direct intervention—unless a faction commits a blatant atrocity or violates Federation treaty space.
* **Key Star Systems (Sector Rim):**
  * **Concordia Station (Sector Mandate):** A massive neutral diplomatic habitat and USFN Frontier Fleet anchorage where Peacekeepers monitor treaty compliance.
  * **Haven-7:** A prosperous Federation protectorate world linking the outer frontier to the rich Old Core trade lanes.
  * *(Off-Map Core: Sol / Earth, Alpha Centauri, Tau Ceti — referenced in story events, arms embargoes, and diplomatic missions.)*

#### Sector Hyper-Junction Star Map
```text
             [UNITED STAR FEDERATION] (Off-Map Core: Earth / Sol)
                        |
                   (Major Trunk)
                        |
                   [Haven-7] (USFN)
                        |
              [Concordia Station] (USFN Mandate / Neutral Hub)
                 /            \
                /              \
      (Northern Junction)   (Eastern Trade Lane)
              /                  \
       [CALEDON] (Neutral)     [Oakhaven] (Vaelor Occupied)
         /     \                  |
        /       \                 |
 [Solace]     [New Geneva]----[Tarsis Reach]----[Khoros]----[VAELOR PRIME]
  (RANS)       (Talos)          (Vaelor)        (Vaelor)      (Vaelor Capital)

    |             |  \             |
    |             |   \            |
[ALCYONE]-----[Vespera] \-----[Cinder]
(RANS Capital) (RANS)          (Talos)
                  \              /
                   \            /
                  [Barrow's Drift] (Talos)
                         |
                         | (Smuggler Run)
                         |
                 [Deadman's Run]----[Port Mirage] (Ashari Syndicate)
```

---

## 5. Bridge Crew, Atmosphere & Campaign Progression

### 5.1 Delegated Bridge Commands
Instead of direct RTS unit micromanagement, the player issues intent-based orders to bridge stations:
* **Astrogator (Navigation):** Plots curved intercepts, `180°` sidewall rolls, orbital insertion, and *Hyper Out* escapes.
* **Tactical / Weapons:** Evaluates target-locked rule-based weapon cards, launches broadsides/strikes, and coordinates counter-missile defense.
* **Electronic Warfare (EW):** Toggles active/passive sensors and tracks live `S / J / D / N` track quality breakdown.
* **Flag Comms (Fleet C2):** Issues Escort Screen formation orders (with transmission delay), hails contacts at light-speed RTT, and dispatches Marine boarding shuttles.
* **Chief Engineer:** Tracks flagship hull and port/starboard sidewall integrity (reactor overdrive & damage control scheduled for later milestones).

### 5.2 Bridge CIC Atmosphere & Audio Feedback
* **Steady Low-Light Battle Stations Theme:** Toggling **Battle Stations** smoothly transitions the bridge from cool naval blue-slate to high-contrast **dim charcoal-slate panels** with muted crimson bezels and a steady **3px crimson bulkhead alert bar** along the top edge (zero distracting oscillation or text wash).
* **Holotank CIC Instrumentation:**
  * Subtle animated radar range-sweep pulse, crosshair axes, and dark-glass edge vignette.
  * Top-left **Visual *Warspite* Status Mini-Diagram** showing live Port Sidewall, Hull, Starboard Sidewall, and PD bars (flashing crimson on impact).
  * Translucent 1-line **Live Bridge Officer Callout Strip** (`[XO]`, `[SENSORS]`, `[TACTICAL]`, `[ASTROGATOR]`, `[FLAG COMMS]`) announcing critical events cleanly before fading out.
  * Pulsing **`●` / `●!`** station notification badges whenever a new option unlocks or an unread hail reply arrives.
* **Bridge Audio Engine (`bridge_audio.gd`):**
  * Authentic single-blast submarine warning klaxon (`assets/audio/klaxon_single.wav`) on new hostile contacts or inbound missile launches.
  * Procedural PCM synthesizer (`AudioStreamWAV`) for General Quarters alert chimes, ascending tactical readiness pings, 3-note subspace comms trills, console clicks, and a quiet looping CIC reactor hum (`SFX: ON / MUTE` toggle).

### 5.3 Mission-Based Campaign Structure
* **Mission Archetypes:**
  * *Diplomatic Escort & Ambush (Mission 01):* Routine approach to Caledon Prime interrupted by unidentified Vaelor Hegemony raiders.
  * *System Infiltration & Recon (Planned — Operation Starfall):* Tracing captured Vaelor nav-cores to a hidden raider staging depot.
  * *Orbital Installation Assault & Wall of Battle Clashes (Planned).*

---

## 6. Technical Architecture (Godot 4.8)

### 6.1 Core Architectural Principles
1. **Decoupled 64-Bit Simulation:** All ship and missile positions, velocities, and accelerations run as pure 64-bit math (`scripts/tactical_simulation.gd` + `scripts/mission_01_bridge_state.gd`) rather than `RigidBody3D`.
2. **Custom Time Compression:** `sim_delta = delta * time_multiplier` is passed into the simulation while the bridge UI, audio, and 3D Optical Feed remain at `1.0x`.
3. **Snapshot Ring-Buffer for Light Delay:** Tracks historical states so the Holotank queries delayed light-cone positions and extrapolates probable courses.
4. **RAM Template Caching & Deferred 3D Staging:** `ship_mesh_builder.gd` caches loaded `.glb` ships (`_ship_glb_cache`), articulated PD turrets (`_turret_glb_cache`), and missiles (`_missile_glb_cache`) in RAM, while `cinematic_action_window.gd` defers heavy 3D ship builds past `_ready()` so the Bridge UI opens immediately even on slow/network storage.

### 6.2 Implemented Scripts, Scenes & 3D PBR Assets
* **Core Scenes:** `scenes/bridge_ui_mockup.tscn` (main bridge + live 3D window), `scenes/cinematic_showcase.tscn` (`F6` standalone 3D cutscene showcase).
* **Core Scripts:** `scripts/mission_01_bridge_state.gd`, `scripts/tactical_simulation.gd`, `scripts/bridge_ui_mockup.gd`, `scripts/bridge_audio.gd`, `scripts/cinematic_action_window.gd`, `scripts/ship_mesh_builder.gd`, `scripts/cinematic_showcase.gd`.
* **3D PBR `.glb` Assets (`assets/models/`):**
  * *Ships:* `warspite.glb` (`CL-14` dorsal decal, 4 outboard plasma plumes), `republic_destroyer.glb` (`DD-42` / `DD-47` shark-mouth escorts), `raider_cruiser.glb` (largest-island filtered, 6 staggered stern plasma plumes), `raider_destroyer.glb`, `marine_shuttle.glb` (*Valkyrie* twin-boom assault cutter).
  * *Articulated Turrets:* `pd_turret_republic.glb` and `pd_turret_raider.glb`, seated flush on sampled GLB dorsal deck vertices with live 3D yaw/pitch tracking, barrel recoil, and exact muzzle-tip tracers.
  * *Missiles (realistically scaled `0.92` / `0.64` units, staggered outer-hull bay launches):* `missile_republic_strike.glb`, `missile_republic_cm.glb`, `missile_raider.glb`, `missile_raider_cm.glb` (*Talon Cluster*).
  * *VFX & Environment:* Procedural 3-layer 3D shader planet (**Caledon Prime** with continents, specular oceans, drifting clouds, night-side city lights, and Rayleigh atmosphere), Voronoi GLB mesh-shattered ship/missile wreckage, turbulent displacement fireballs, shockwave rings, and procedural deep-space nebula sky shader.

---

## 7. Mission 01: *Diplomatic Immunity* (Implemented Vertical Slice)
* **Friendly Force (Task Group 14.2):** *RANS Warspite* (`CL-14`, Flagship & Diplomatic Transport), *RANS Spitfire* (`DD-42`, Counter-Missile & PD Escort), *RANS Gallant* (`DD-47`, Strike & Screen Escort).
* **Hostile Force (Unidentified → Unmasked as 3rd Raider Squadron, *The Vaelor Hegemony*):**
  * Forward Ambush Wing: 2× Raider Fast-Attack Destroyers (`T+08:00` contact report).
  * Heavy Strike Group: 2× Raider Battlecruisers (*VHCS Iron Talon* & *VHCS Black Spire*, `T+14:00` spoiler-free missile launch report, 2× Hegemony *Talon Cluster* counter-missile salvos, close-range crimson energy weapons, variable commander morale).
* **Mission Objectives & Outcomes:**
  * **Victory:** Neutralize the hostile battlecruisers (destroy, force surrender, or drive to hyper out) AND enter parking orbit above **Caledon Prime** (`Plot Orbit: Caledon Prime`). Bonus: dispatch Marines to a surrendered cruiser to capture Vaelor Hegemony intelligence.
  * **Escaped:** Plot `Hyper Out` and reach the system Hyper-Limit safely.
  * **Defeat:** *RANS Warspite* hull integrity reaches `0%`.
* **Automated Verification:** Headless Godot 4.8 test suites (`tests/test_tactical_math.gd`, `tests/test_mission_timeline.gd`, `tests/test_bridge_command_state.gd`) validate Newtonian physics, light-delay reporting, EW math, layered defense, boarding intel capture, and mission outcomes.
