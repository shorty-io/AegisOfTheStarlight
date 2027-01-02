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
  * **The Republic of Alcyone (RANS):** Agile, high-tech maritime republic (Player Faction); sleek naval steel-grey / cyan stealth-wedge warships with dorsal hull insignia and shark-mouth escort destroyers.
  * **The Vaelor Hegemony (VHN):** Expansionist industrial dictatorship (Primary Enemy); dark charcoal-gunmetal and weathered crimson split-prow raiders operating without transponders.
  * **Caledon (CSDF), Kagura Commonwealth (KSDF), United Star Federation (USFN), Talos Confederacy (TDF) & Ashari Syndicate:** Neutral hyper-junction powers, armed industrial enclaves, frontier buffer states, and lawless privateer cartels shaping the wider sector campaign (see §4.4).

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
  * **Sidewall Stress vs. Generator Collapse (`CombatEngine` Rule):** An intact but stressed sidewall (`> 0 HP`) slowly bleeds thermal load and recharges capacitors passively (`~0.03–0.07 HP/s`, taking ~25–35 minutes of sim time to recover). Once a sidewall **collapses to `0 HP`**, its emitter nodes are blown and it **does not passively regenerate** — the ship must roll `180°` to its intact opposite sidewall and use **Engineering → Damage Control** (repairs collapsed emitters up to `50%`) or **Sidewall Capacitor Boost** to bring it back online.
  * Fore and aft **Throats** are unshielded weak points.

### 3.2 Light-Speed Sensor Delay, Grav-Drive Stealth & Wedge Spin-Up
* **Information Age ("Ghost" Mechanics):** Sensor data travels at the speed of light. Enemy contacts light-minutes away are rendered on the Holotank as translucent "Ghost" tracks showing their historical position, strictly preventing spoilers before delayed emissions arrive.
* **Predictive Cones & Probable Courses:** The tactical computer projects probability envelopes and light-delayed probable enemy trajectories inside the 2.8× Zoom Inset.
* **Sensor Modes:** Ships run **Passive Sensors** (stealthy, relies on enemy gravitic wedge flares) or **Active Radar** (boosts track quality, improves friendly CM/broadside accuracy, extends passive detection ranges, and degrades hostile counter-missile intercept rates, at the cost of broadcasting emissions across the system and alerting dark contacts).
* **Grav-Drive Stealth & Wedge Spin-Up (`CombatEngine` Universal Rule):** Visibility is governed automatically by each hull's `DriveState` and `SensorMode` rather than per-mission reveal scripts:
  * **`OFFLINE` (Running Dark / Ballistic Drift):** A ship with its Gravity Wedge down and sensors on `PASSIVE` drifts silently on existing inertia with **zero acceleration** and **sidewalls offline**. It is **invisible on passive gravitic sensors** outside close thermal/optical range (`0.45 lm` passive, or `~1.12 lm` if probed by an opposing ship's Active Sensors), unless it activates Active Radar or fires weapons.
  * **`SPINNING_UP` (Wedge Spin-Up Window):** Bringing a Gravity Wedge online from cold/offline takes **`6 minutes` (`360 s`)**. The moment spin-up begins, the gravitic spike **immediately lights up on sensors** (`WEDGE_DETECTED`), but acceleration, sidewalls, and offensive fire remain offline until spin-up completes—creating a decisive tactical window for ambushers or opportunistic first strikes.
  * **`ONLINE`:** Full thrust, sidewalls active and regenerating, and passively detectable across the tactical envelope (`12.0 lm`, `×1.35` on Active Sensors). Mission scripts only define when an AI triggers its drive or active probing; `CombatEngine` handles all detection, spin-up timing, and Holotank visibility automatically.

### 3.3 The Missile Storm, Rule-Based Fire Control & Layered Defense
Combat unfolds across two distinct range bands:

1. **Target-Driven, Rule-Based Tactical Console:** Clicking any hostile contact or inbound missile salvo on the Holotank locks yellow-amber **Target Lock Brackets (`[ ]` + `LOCK` / `CM LOCK`)** and automatically opens `TACTICAL`. Available weapon systems appear as scannable **Action Cards** with live `0–100%` readiness bars (driven by range, reload state, magazine count, and transmission status).
2. **Smart PN-Guided Missiles & Two-Way Counter-Missile Defense:**
   * Enemy anti-ship missiles use proportional-navigation guidance with finite drive fuel (allowing evasive maneuvers to bleed fuel endurance).
   * **Friendly Layered Defense ("Aegis" System):**
     * **Electronic Warfare (EW):** Jamming and decoy mitigation.
     * **Counter-Missiles (*RANS Spitfire*):** High-G proportional-navigation interceptors launched to shred inbound waves mid-space (`0.45 – 3.2 lm` envelope). Once an inbound salvo closes inside **`0.45 lm`** (minimum CM arming & PN lock threshold), counter-missiles can no longer be launched against it and defense falls back to terminal Point Defense and Sidewalls.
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
| **Ship Class** | **Acceleration** | **Primary Role** | **Key Mechanics** |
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

| **Faction Stat** | **Campaign Control** | **Tactical Impact on the Holotank** |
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
| **Faction** | **Navy Prefix** | **Alignment & Role** | **Industry** | **Economy** | **R&D Tier** | **Sensor/EW** | **Crew Quality** | **Political Will** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Republic of Alcyone** | `RANS` | Player Faction *(Agile, high-tech maritime republic)* | 5 | 7 | 8 | 8 | 8 | 6 |
| **Vaelor Hegemony** | `VHN` | Primary Enemy *(Expansionist industrial dictatorship)* | 9 | 7 | 5 | 4 | 5 | 8 |
| **Caledon** | `CSDF` | Strategic Neutral / Key Ally *(Wealthy hyper-junction fortress)* | 4 | 8 | 7 | 8 | 7 | 7 |
| **Kagura Commonwealth** | `KSDF` | Armed Neutral / Industrial Enclave *(High-precision shipwrights & neutral arbiter)* | 6 | 8 | 9 | 8 | 8 | 5 |
| **United Star Federation** | `USFN` | Galactic Superpower *(Ancient UN-style core federation; neutral)* | 10 | 10 | 8 | 6 | 5 | 3 |
| **Talos Confederacy** | `TDF` | Contested Buffer Zone *(Fractious league of frontier worlds)* | 3 | 5 | 4 | 5 | 4 | 3 |
| **Ashari Syndicate** | `Privateers` | Lawless Wildcard *(Mercenary cartel & black-market raiders)* | 3 | 6* | 5* | 6* | 6* | 4* |

*\*Indicative starting values for Ashari Syndicate (pending final balancing).*

#### Featured Neutral Power: The Kagura Commonwealth (`KSDF`)
* **Origin & Culture:** Founded three centuries ago by Japanese diaspora colonists seeking cultural autonomy beyond the Old Core Worlds. Rather than sprawling across multiple systems, Kagura poured generations of engineering into a single, densely industrialized binary star system—turning its orbital shipyards, Lagrange habitats, and asteroid belts into a self-sufficient fortress-enclave.
* **Government & Neutrality:** Governed by the **Kagura Diet**, a constitutional parliamentary council blending consensus-driven corporate-guild technocracy with strict defensive isolationism. Under the *Kagura Neutrality Accord*, the system sells precision civilian drive components and dual-use sensors to all powers while barring foreign warships from entering its inner hyper-limit without formal diplomatic clearance.
* **Military Doctrine (`KSDF` — Kagura Self-Defense Force):**
  * **Quality Over Mass:** Lacking multi-system population depth (**Industry: 6**, **Political Will: 5**), Kagura avoids wars of attrition. Instead, the `KSDF` maintains a compact, razor-sharp home defense fleet built around **R&D Tier 9** point-defense networks, ultra-clean stealth hull coatings, and long-range multi-drive standoff missiles.
  * **Visual Identity (for future 3D assets):** Sleek, origami-faceted white-and-indigo ceramic-composite hulls with gold-bronze radiator vanes and vertical dorsal sensor fins.
* **Campaign & Story-Tree Hooks (`FactionData.gd`):**
  * **Trade & Refit Hub:** Securing a commercial treaty with Kagura grants `+1` **Economic Output** or unlocks bespoke `KSDF` micro-electronics upgrades for Republic counter-missiles.
  * **Flashpoint Tension:** Positioned directly along the **Eastern Trade Lane** between Vaelor-occupied *Oakhaven* and *Concordia Station*, Kagura's outer perimeter is frequently probed by Vaelor raiders—creating natural rescue, joint-patrol, or diplomatic mediation missions.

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
                 /                            /                    (Northern Junction)   (Eastern Trade Lane)
              /                         [CALEDON] (Neutral)     [KAGURA] (Neutral Enclave)
         /     \                  |
        /       \                 |
 [Solace]     [New Geneva]--[Veridian]--[Oakhaven] (Vaelor Occupied)
  (RANS)       (Talos)      (Neutral/     |
    |             |         RANS Mandate) |
    |             |  \      [Tarsis Reach]----[Khoros]----[VAELOR PRIME]
    |             |   \       (Vaelor)        (Vaelor)      (Vaelor Capital)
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

### 4.5 Sector Astronomical Atlas & Star System Gazetteer
Hyper-limit radii scale directly with primary stellar mass and luminosity—meaning hotter, brighter F- and A-type systems force long multi-hour transits from the hyper-limit to inner worlds, whereas dim M-dwarf systems allow rapid ambush translations right into missile range.

#### Republic of Alcyone (`RANS`) Systems
* **Alcyone (Capital System)**
  * **Primary Star:** *Alcyone A* (G0V yellow-white main sequence, `1.12 M☉`) & distant companion *Alcyone B* (K4V orange dwarf at `410 AU`).
  * **Hyper-Limit Radius:** `14.8 lm` (`1.78 AU`).
  * **Planetary Architecture:**
    1. *Scylla* — Scorched iron-silicate planet (`0.38 AU`); automated solar-collector arrays.
    2. **Alcyone Prime** — Temperate ocean-archipelago terrestrial world (`1.18 AU`, `1.04 g`, `78%` ocean coverage); capital city **New Portsmouth** and orbital *Highgate Fleet Yards*.
    3. *Pelagos* — Sub-glacial ocean moon orbiting the blue ice giant *Nereus* (`4.9 AU`); major deuterium-3 fuel refining hub.
    4. *The Reef* — Dense carbonaceous asteroid belt (`2.7 AU`) housing hidden naval munitions depots and sensor test ranges.
  * **Tactical & Visual Notes:** Deep sapphire-blue oceans and sprawling island arcs; bright white-gold solar glare.
* **Vespera**
  * **Primary Star:** *Vespera* (K1V orange main sequence, `0.84 M☉`).
  * **Hyper-Limit Radius:** `9.2 lm` (`1.11 AU`).
  * **Planetary Architecture:**
    1. **Vespera II (Aurelia)** — Cool, amber-steppe terrestrial world (`0.72 AU`, `0.92 g`); primary agricultural exporter and forward cruiser base.
    2. *Vespera IV (Tartarus)* — Volcanic super-Earth (`1.6 AU`) rich in heavy metals and super-dense armor plating alloys.
  * **Tactical & Visual Notes:** Warm golden-amber starlight; heavily patrolled border bastion watching the Talos frontier.
* **Solace**
  * **Primary Star:** *Solace* (G5V yellow main sequence, `0.95 M☉`).
  * **Hyper-Limit Radius:** `11.5 lm` (`1.38 AU`).
  * **Planetary Architecture:**
    1. **Solace III (Halcyon)** — Mild forest-and-fjord world (`0.91 AU`, `0.98 g`); home to the *RANS Naval War College* and electronics R&D labs.
    2. *Solace V (Boreas)* — Ringed gas giant (`5.4 AU`) with 14 moons used for live-fire missile trials.
  * **Tactical & Visual Notes:** Quiet backwater link to Caledon; low background sensor clutter.

#### Neutral Enclaves & Superpower Hubs
* **Caledon (`CSDF` — Mission 01 Setting)**
  * **Primary Star:** *Caledon* (F8V white-yellow main sequence, `1.18 M☉`).
  * **Hyper-Limit Radius:** `16.4 lm` (`1.97 AU`) — wide outer approach zone ideal for long-range sensor pickets and ambush intercepts.
  * **Planetary Architecture:**
    1. *Caledon I (Cinder-Rock)* — Tidally locked basaltic planet (`0.42 AU`).
    2. **Caledon Prime (Caledon II)** — Cool, temperate maritime-highland world (`1.34 AU`, `1.01 g`, `66%` ocean); ringed by three customs & hyper-transit control stations (*Highwatch*, *Aegis-One*, *Meridian*).
    3. *Caledon III (Goliath)* — Massive banded gas giant (`6.1 AU`) with an extensive silicate-ice ring system; *CSDF* covert sensor buoys hide within its Trojan points.
  * **Tactical & Visual Notes:** Crisp white-silver F-star light; featured 3D shader planet in Mission 01 (*Diplomatic Immunity*).
* **Kagura (`KSDF` — Neutral Industrial Enclave)**
  * **Primary Star:** Close binary pair — *Amaterasu* (G2V yellow-white, `1.03 M☉`) and *Tsukuyomi* (K3V orange dwarf, `0.78 M☉`) separated by `0.18 AU` (P-type circumbinary orbits).
  * **Hyper-Limit Radius:** `15.6 lm` (`1.88 AU`).
  * **Planetary Architecture:**
    1. *Kagura I (Kurogane)* — Metal-rich mercury-class world (`0.48 AU`) strip-mined by autonomous drones.
    2. **Kagura II (Mizuho)** — Verdant, mist-shrouded terrace-continent terrestrial world (`1.26 AU`, `0.97 g`); seat of the **Kagura Diet** in *Shin-Kyoto* and orbital *Kure-7 Precision Shipyards*.
    3. *The Jade Ring (Kagura Belt)* — Mineral-dense asteroid belt (`2.9–3.4 AU`) packed with rotating O'Neill-style industrial habitats, sensor-calibration arrays, and automated defense satellites.
    4. *Kagura IV (Ryujin)* — Pale-indigo ice giant (`7.8 AU`) with high-altitude helium-3 scoop platforms.
  * **Tactical & Visual Notes:** Distinctive twin-shadow binary illumination; intense electronic warfare background noise near *The Jade Ring* degrades uncalibrated passive sensors.
* **Concordia Station (`USFN` Sector Mandate)**
  * **Primary Star:** *Concordia* (A7V white main sequence, `1.75 M☉` — bright blue-white star).
  * **Hyper-Limit Radius:** `26.5 lm` (`3.19 AU`) — vast hyper-limit requiring dedicated courier boats and long transit times.
  * **Planetary Architecture:**
    1. *No habitable terrestrial planets*; system consists of three gas giants and an inner Trojan cluster (`2.4 AU`).
    2. **Concordia Habitat** — A `42 km` dual-wheel diplomatic cylinder and *USFN* Frontier Fleet anchorage orbiting at the L4 point of the gas giant *Pax* (`3.8 AU`).
  * **Tactical & Visual Notes:** Stark blue-white A-star glare; strict weapons-safed treaty exclusion zone enforced by *USFN* dreadnoughts.
* **Haven-7 (`USFN` Protectorate)**
  * **Primary Star:** *Haven* (G3V yellow main sequence, `0.99 M☉`).
  * **Hyper-Limit Radius:** `12.8 lm` (`1.54 AU`).
  * **Planetary Architecture:**
    1. **Haven-7 (Haven III)** — Densely populated continental garden world (`1.02 AU`, `1.00 g`); major banking, customs, and bulk-freight transfer hub linking the rim to the Old Core.
  * **Tactical & Visual Notes:** Heavy civilian merchant transponder traffic creates dense Holotank clutter.

#### Vaelor Hegemony (`VHN`) Systems
* **Vaelor Prime (Hegemony Capital)**
  * **Primary Star:** *Vaelor* (K2V orange main sequence, `0.81 M☉`).
  * **Hyper-Limit Radius:** `8.6 lm` (`1.03 AU`).
  * **Planetary Architecture:**
    1. **Vaelor Prime (Vaelor II)** — Heavy-gravity (`1.24 g`), overcast industrial super-Earth (`0.68 AU`) covered in sprawling foundry megacities and orbital slipway rings.
    2. *Vaelor III (Furnace)* — Sulfuric greenhouse world (`1.1 AU`) surrounded by orbital chemical-propellant refineries.
    3. *Vaelor IV (Kronos)* — Dark, turbulent super-Jovian (`4.5 AU`) ringed by massive *VHN* naval fortresses.
  * **Tactical & Visual Notes:** Deep burnt-orange starlight; extraordinarily dense orbital defense grids.
* **Khoros**
  * **Primary Star:** *Khoros* (M0V red-orange dwarf, `0.58 M☉`).
  * **Hyper-Limit Radius:** `5.4 lm` (`0.65 AU`) — tight hyper-limit enabling rapid fleet sorties.
  * **Planetary Architecture:**
    1. **Khoros Prime (Khoros II)** — Cold, arid tundra world (`0.36 AU`, `1.08 g`); primary *VHN* fleet academy and armored ground-force staging ground.
    2. *Khoros Belt* — Iron-nickel debris field (`1.4 AU`) mined for mass-produced hull plating.
  * **Tactical & Visual Notes:** Dim crimson-amber lighting; short engagement distances from translation to planet.
* **Tarsis Reach**
  * **Primary Star:** *Tarsis* (F9V yellow-white star, `1.14 M☉`).
  * **Hyper-Limit Radius:** `15.2 lm` (`1.83 AU`).
  * **Planetary Architecture:**
    1. *Tarsis I* — Cratered airless moonlet chain (`0.5 AU`).
    2. **Tarsis IV (Bastion)** — Cold, wind-scoured plateau world (`1.45 AU`); forward *VHN* logistics depot, missile magazine stockpile, and raider drydock (*Operation Starfall* target zone).
  * **Tactical & Visual Notes:** Sparse outer system with steep gravity wells around *Tarsis IV* ideal for slingshot maneuvers.
* **Oakhaven (Vaelor Occupied — Formerly Independent)**
  * **Primary Star:** *Oakhaven* (G6V yellow main sequence, `0.93 M☉`).
  * **Hyper-Limit Radius:** `11.0 lm` (`1.32 AU`).
  * **Planetary Architecture:**
    1. **Oakhaven II (Verdant)** — Temperate river-valley agricultural world (`0.88 AU`, `0.96 g`); under *VHN* martial law, supplying rations and raw ores to the Vaelor war machine while hosting an active underground resistance.
  * **Tactical & Visual Notes:** Flashpoint border system directly adjacent to neutral *Kagura* and the Alcyone-guaranteed buffer republic of *Veridian*.

#### Neutral Sovereignty Buffer (`VSDF` — Alcyone Mandate)
* **Veridian (`VSDF` — Veridian Free Republic)**
  * **Primary Star:** *Veridian* (G4V yellow main sequence, `0.97 M☉`).
  * **Hyper-Limit Radius:** `12.2 lm` (`1.47 AU`).
  * **Mandate & Stats:** Guaranteed by the **Veridian Charter** (Republic of Alcyone Sovereignty Mandate). *Industry: `4` · Economy: `6` · R&D Tier: `5` · Sensor/EW: `6` · Crew Quality: `6` · Political Will: `8`.*
  * **Planetary Architecture & Defenses:**
    1. *Veridian I (Silt)* — Dusty twilight-band inner rock (`0.44 AU`) with automated solar-mirror arrays.
    2. **Veridian II (Linden)** — Lush archipelago-and-meadow world (`0.98 AU`, `0.99 g`), capital *Port Valen*, hosting **Charter Spire** (RANS treaty liaison station).
    3. **Armistice Defense Line** — Stationary orbital defense fortresses **ODP Ironwatch** and **ODP Wardstone**, anchored along the *Oakhaven* hyper-limit approach and supported by a resident `RANS` picket detachment.
    4. *Veridian III (Aureole)* — Ringed pale-gold gas giant (`3.80 AU`) with early-warning sensor buoys.
  * **Tactical & Visual Notes:** Strategic cork between *New Geneva* and Vaelor-occupied *Oakhaven*; site of the **Mission 03 Opening 3D Event** (*Fall of the Armistice Line*).

#### Talos Confederacy (`TDF`) & Frontier Wildcard Systems
* **New Geneva (`TDF` — Northern Frontier)**
  * **Primary Star:** *Geneva* (G8V yellow-orange main sequence, `0.89 M☉`).
  * **Hyper-Limit Radius:** `10.1 lm` (`1.21 AU`).
  * **Planetary Architecture:**
    1. **New Geneva II** — Cool highland-lake world (`0.81 AU`, `0.94 g`); seat of the fractious *Talos Confederate Assembly* and neutral diplomatic backchannel.
  * **Tactical & Visual Notes:** Weak orbital defenses; frequently caught between *Caledon*, *Oakhaven*, and *Alcyone*.
* **Cinder (`TDF` — Contested Mining World)**
  * **Primary Star:** *Cinder* (M1V red dwarf, `0.51 M☉`).
  * **Hyper-Limit Radius:** `4.6 lm` (`0.55 AU`).
  * **Planetary Architecture:**
    1. **Cinder I (Ashfall)** — Tidally locked twilight-zone mining world (`0.24 AU`); rich in rare-earth sensor superconductors coveted by both *RANS* and *VHN*.
  * **Tactical & Visual Notes:** Deep red-dwarf illumination; razor-thin hyper-limit means fleets translate almost immediately into missile range.
* **Barrow's Drift (`TDF` — Southern Junction)**
  * **Primary Star:** *Barrow* (K5V orange dwarf, `0.71 M☉`).
  * **Hyper-Limit Radius:** `7.3 lm` (`0.88 AU`).
  * **Planetary Architecture:**
    1. *Barrow's Drift* — No habitable terrestrial planets; consists of a shattered proto-planet debris disk (`0.6–1.9 AU`) and *Drift-9*, a hollowed-out carbonaceous asteroid serving as a freeport refueling depot.
  * **Tactical & Visual Notes:** Dense navigational hazards and ice-dust clouds attenuate active radar range by `15%`.
* **Deadman's Run & Port Mirage (`Ashari Syndicate` — Lawless Space)**
  * **Primary Star (*Deadman's Run*):** *Erebus* (M3V flare red dwarf, `0.34 M☉`) — volatile stellar flares spike background radiation; hyper-limit `3.1 lm`.
  * **Primary Star (*Port Mirage*):** *Mirage* (K7V orange-red dwarf, `0.64 M☉` surrounded by a dense circumstellar dust nebula); hyper-limit `6.2 lm`.
  * **Planetary Architecture:**
    1. *Deadman's Run:* Uninhabited comet-swarm bottleneck where Syndicate corsairs ambush merchant convoys using stellar flare cover.
    2. **Port Mirage (Mirage III):** Moon-sized hollowed nickel-iron planetoid (`0.52 AU`) disguised inside a reflective cometary dust cloud; headquarters of the **Ashari Syndicate** black-market shipyards and mercenary auction houses.
  * **Tactical & Visual Notes:** High sensor ghosting, unpredictable stellar radiation bursts, and unflagged privateer squadrons.

### 4.6 Dramatis Personae (Key Personnel Registry)
| **Name** | **Faction** | **Role / Function** | **Notes & First Appearance** |
| :--- | :--- | :--- | :--- |
| **Fleet Admiral Alistair Vance** | Republic of Alcyone (`RANS`) | Commander-in-Chief, Republic Home Fleet *(Highgate Command, Alcyone)* | Issues eyes-only encrypted subspace briefings to Task Group 14.2 (*Mission 01: Diplomatic Immunity*). |
| **Commander Clara Thorne** | Republic of Alcyone (`RANS` / `RNI`) | Chief Threat Analyst, Republic Naval Intelligence *(Highgate Command, Alcyone)* | Of Japanese heritage; delivers tactical & signals intelligence breakdowns alongside Admiral Vance (*Mission 02A*, *Mission 02B*, and *Mission 03*). |
| **Dr. Henrik Lindqvist** | Republic of Alcyone (`RANS` / `BuWeaps`) | Chief Ordnance & Propulsion Scientist, Alcyone Navy R&D Directorate | Architect of the covert two-stage *Glaive* strike missile program; briefs Task Group 14.2 on the prototype trial and validates combat telemetry (*Mission 03: Operation Glaive*). |
| **Special Envoy / Ambassador Elena Rostova** | Republic of Alcyone (`RANS`) | Senior Republic Diplomatic Envoy & Permanent Representative at Concordia | Travels covertly aboard *RANS Warspite* to negotiate the Caledon Accord (*Mission 01*); later testifies before the USF Interstellar Assembly (*Post-Mission 05: The Concordia Hearing*). |
| **High Speaker Julian Mercer** | United Star Federation (`USFN`) | Presiding Chair, USF Interstellar Assembly *(Concordia Station)* | Presides over the emergency Concordia hearing on the New Geneva incident; announces the Assembly's rejection of Vaelor sanctions and its bilateral peace recommendation (*Post-Mission 05*). |
| **Legate Damien Korr** | Vaelor Hegemony (`VHN`) | Chief Hegemony Delegate, Interstellar Assembly *(Concordia Station)* | Denies Hegemony involvement in New Geneva and counter-accuses Alcyone of fabricating the ambush to drag the Federation into war (*Post-Mission 05*). |
| **Governor Tarek Solis** | Talos Confederacy — Cinder (`TDF`) | Elected Planetary Governor of *Cinder I (Ashfall)* | Leads Cinder's pro-independence majority seeking a formal alliance with Alcyone against the pro-Vaelor *Brotherhood of Ashfall* (*Mission 06: Twilight Envoy*). |
| **Station Master Fiona MacAllister** | Caledon (`CSDF`) | Station Master, *Highwatch Orbital Control* *(Caledon Prime)* | Commands Caledon Prime's orbital traffic and customs defense grid; welcomes *TG 14.2* into parking orbit (*Mission 01 Victory*). |
| **Ambassador Duncan Haldane** | Caledon (`CSDF` / Parliament) | Senior Diplomatic Envoy, Caledon Parliament | Condemns the raider assault (filing an official protest with the `USFN` if *The Vaelor Hegemony* is unmasked) and champions a formal Republic–Caledon partnership (*Mission 01 Victory*). |
| **High Admiral Viktor Kaelen** | Vaelor Hegemony (`VHN`) | Commander, Vaelor 1st Assault Fleet | Cold, calculating aristocratic architect of the Veridian mid-system pincer and *Scythe* standoff ambush; broadcasts the surrender ultimatum to Linden (*Act II Opening Event: The Fall of the Armistice Line*). Primary RNI Person of Interest for Act II. |

---

## 5. Bridge Crew, Atmosphere & Campaign Progression

### 5.1 Delegated Bridge Commands
Instead of direct RTS unit micromanagement, the player issues intent-based orders to bridge stations:

* **Astrogator (Navigation):** Plots curved intercepts, `180°` sidewall rolls (requires Battle Stations), orbital insertion, and *Hyper Out* escapes.
* **Tactical / Weapons:** Evaluates target-locked rule-based weapon cards (requires Battle Stations), launches broadsides/strikes, and coordinates counter-missile defense (with enemy counter-missile launch callouts).
* **Electronic Warfare (EW):** Toggles active/passive sensors and tracks live `S / J / D / N` track quality breakdown.
* **Flag Comms (Fleet C2):** Issues Escort Screen formation orders (with transmission delay), hails contacts at light-speed RTT, and dispatches Marine boarding shuttles (with voiced Marine intel confirmation).
* **Chief Engineer:** Manages flagship hull and port/starboard sidewall integrity, Damage Control, Sidewall Boost, Reactor Overdrive, and emergency Missile Tube Repair when sidewall breaches knock tubes offline.

### 5.2 Bridge CIC Atmosphere & Audio Feedback
* **Steady Low-Light Battle Stations Theme:** Toggling **Battle Stations** smoothly transitions the bridge from cool naval blue-slate to high-contrast **dim charcoal-slate panels** with muted crimson bezels, a steady **3px crimson bulkhead alert bar** along the top edge, and unlocks Tactical fire control and Astrogator sidewall roll maneuvers.
* **Holotank CIC Instrumentation:**
  * Subtle animated radar range-sweep pulse, dotted faction-colored missile maximum-range rings around friendly task forces, crosshair axes, and dark-glass edge vignette.
  * Top-left **Visual *Warspite* Status Mini-Diagram** showing live Port Sidewall, Hull, Starboard Sidewall, and PD bars (flashing crimson on impact).
  * Translucent 1-line **Live Bridge Officer Callout Strip** (`[XO]`, `[SENSORS]`, `[TACTICAL]`, `[ASTROGATOR]`, `[FLAG COMMS]`, `[ENGINEERING]`) announcing critical events cleanly before fading out.
  * Pulsing **`●` / `●!`** station notification badges whenever a new option unlocks or an unread hail reply arrives.
* **Bridge Audio Engine (`bridge_audio.gd`):**
  * Urgent two-tone gravitic sensor ping on new hostile contacts or inbound missile launches, plus dedicated voice callouts (Marine intel capture, missile tube damage).
  * Procedural PCM synthesizer (`AudioStreamWAV`) for General Quarters alert chimes, ascending tactical readiness pings, 3-note subspace comms trills, console clicks, and a quiet looping CIC reactor hum (`SFX: ON / MUTE` toggle).

### 5.3 Mission-Based Campaign Structure
* **Mission Archetypes:**
  * *Diplomatic Escort & Ambush (Mission 01):* Routine approach to Caledon Prime interrupted by unidentified Vaelor Hegemony raiders.
  * *System Infiltration & Recon (Planned — Operation Starfall):* Tracing captured Vaelor nav-cores to a hidden raider staging depot in *Tarsis Reach*.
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
  * Heavy Strike Group: 2× Raider Battlecruisers (*VHN Iron Talon* & *VHN Black Spire*, `T+14:00` spoiler-free missile launch report, 2× Hegemony *Talon Cluster* counter-missile salvos, close-range crimson energy weapons, variable commander morale).
* **Mission Objectives & Outcomes:**
  * **Victory:** Neutralize the hostile battlecruisers (destroy, force surrender, or drive to hyper out) AND enter parking orbit above **Caledon Prime** (`Plot Orbit: Caledon Prime`). Bonus: dispatch Marines to a surrendered cruiser to capture Vaelor Hegemony intelligence.
  * **Escaped:** Plot `Hyper Out` and reach the system Hyper-Limit safely.
  * **Defeat:** *RANS Warspite* hull integrity reaches `0%`.
* **Automated Verification:** Headless Godot 4.8 test suites (`tests/test_tactical_math.gd`, `tests/test_mission_timeline.gd`, `tests/test_bridge_command_state.gd`) validate Newtonian physics, light-delay reporting, EW math, layered defense, boarding intel capture, and mission outcomes.

---

### 4.7 Faction-Asymmetric Weapons & Hull Engineering Matrix (`MissileData.gd` & `ShipData.gd`)

#### Missile Doctrines (`MissileData.gd`)
Each faction's ordnance is parameterized by **powered envelope (`max_range_lm`)**, **fuel endurance (`burn_duration_s`)**, **drive acceleration (`acceleration_g`)**, **drive stages (`1–3`)**, **ECCM tracking resistance (`tracking_eccm`)**, **warhead damage & armor penetration**, and **PD evasion**.

| **Faction** | **Standard Anti-Ship Missile** | **Stages** | **Envelope** | **Burn** | **Accel** | **ECCM** | **Damage** | **Armor Pen** | **Doctrine Feel** |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Republic (`RANS`)** | *Mk-14 Starlance* | 1 | `7.5 lm` | `210 s` | `42k G` | `0.85` | `58` | `0.55` | Single-stage mainstay; out-ranges Vaelor Iron Pikes with crisp ECCM |
| **Republic (`RANS`)** | *RANS-M3 Glaive* | 2 | `10.2 lm` | `285 s` | `50k G` | `0.90` | `62` | `0.60` | Act II two-stage standoff missile; edges out Vaelor's *Scythe* |
| **Vaelor (`VHN`)** | *Iron Pike Mk-IV* | 1 | `5.8 lm` | `175 s` | `31k G` | `0.55` | `42` | `0.35` | Shorter range & decoy-vulnerable, but brutal warhead punch |
| **Vaelor (`VHN`)** | *VHN-M2 Scythe* | 2 | `9.4 lm` | `265 s` | `44k G` | `0.72` | `52` | `0.52` | Act II two-stage shock standoff weapon fielded during Veridian invasion |
| **Kagura (`KSDF`)** | *Hayabusa-9* | 3 | `9.2 lm` | `260 s` | `48k G` | `0.95` | `30` | `0.55` | Extreme standoff sniper ordnance; nearly immune to EW |
| **Caledon (`CSDF`)** | *Claymore-VII* | 2 | `7.0 lm` | `200 s` | `38k G` | `0.80` | `36` | `0.40` | Balanced defensive hyper-junction missile |
| **Federation (`USFN`)** | *Aegis-XII Heavy* | 2 | `8.0 lm` | `230 s` | `36k G` | `0.75` | `48` | `0.50` | Heavy capital standoff warheads |
| **Talos (`TDF`)** | *Frontier-III* | 1 | `4.8 lm` | `150 s` | `28k G` | `0.50` | `32` | `0.25` | Older export ordnance; forces closer brawls |
| **Ashari (`Privateers`)** | *Viper-X* | 1 | `5.5 lm` | `160 s` | `39k G` | `0.65` | `36` | `0.30` | High-G sprint ambush missiles with short fuel burn |

*(Dedicated Counter-Missile variants — e.g. Republic **Mk-9 Sparrow** vs. Vaelor **Talon Cluster** — mirror each faction's acceleration and ECCM profile.)*

#### Ship Propulsion, Layered Survivability & Magazine Specs (`ShipData.gd`)
Each hull class defines **forward acceleration (`max_acceleration_g`)**, **180° flip-and-burn time (`turnover_time_s`)**, **sidewall roll time (`roll_time_s`)**, **sidewall HP & regen**, **hull armor mitigation (`armor_rating`, `0.0–0.65`)**, **internal hull HP**, **broadside tubes & missile magazine capacity**, **external pod racks**, **counter-missile launchers/magazines**, and **close-range energy DPS**.

| **Ship Class** | **Faction** | **Accel** | **Flip** | **Sidewall** | **Armor** | **Hull** | **Tubes** | **Magazine** | **CM Mag** | **Energy DPS** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| ***RANS Spectre* (`FF-19`)** | `RANS` | `560 G` | `10 s` | `65` | `15%` | `60` | `2` | `12` | `8` | `6 /s` |
| ***RANS Spitfire / Gallant* (`DD`)** | `RANS` | `490 G` | `13 s` | `85` | `20%` | `80` | `4` | `24` | `16` | `10 /s` |
| ***RANS Warspite* (`CL-14`)** | `RANS` | `430 G` | `16 s` | `110` | `25%` | `100` | `6` | `36` (+1 Pod) | `12` | `18 /s` |
| **VHN Raider Destroyer (`DD`)** | `VHN` | `440 G` | `16 s` | `70` | `32%` | `85` | `4` | `20` | `8` | `11 /s` |
| **VHN Raider Battlecruiser (`BC`)** | `VHN` | `340 G` | `24 s` | `95` | `45%` | `140` | `8` | `48` | `16` | `24 /s` |
| ***VHN Hammerfall* (`CA/DN-Lite`)** | `VHN` | `260 G` | `30 s` | `130` | `55%` | `200` | `10` | `64` | `24` | `34 /s` |
| **KSDF Escort Corvette (`CT`)** | `KSDF` | `600 G` | `9 s` | `90` | `18%` | `65` | `3` | `18` | `16` | `12 /s` |
| **VHN Blockade Runner (`Q-Ship`)** | `VHN` | `290 G` | `28 s` | `80` | `35%` | `110` | `4` | `16` | `8` | `8 /s` |

---

## 8. Campaign Branching & Act I Follow-On Missions

### 8.1 Campaign Branch Logic (Post-Mission 01)
```mermaid
flowchart LR
    M01["Mission 01: Diplomatic Immunity\n(Caledon System)"]
    M02A["Mission 02A: Operation Starfall\n(Tarsis Reach — Depot Raid)"]
    M02B["Mission 02B: Ghost Trail\n(New Geneva — Convoy Interdiction)"]
    M03A["Mission 03: Reinforced Starfall\n(Tarsis Reach — VHN +1 Will)"]
    M03B["Mission 03: Defense of Vespera\n(Republic Frontier)"]

    M01 -->|"Branch A: intel_captured == true"| M02A
    M01 -->|"Branch B: intel_captured == false"| M02B
    M02B -->|"Nav-Core Captured / Partial Intel"| M03A
    M02B -->|"Convoy Escaped / Hyper Out"| M03B
    M02A -->|"Aborted Raid"| M03B
```

* **Branch A — Unmasked (`intel_captured == true`):** You boarded a surrendered cruiser in Mission 01 and extracted Vaelor Hegemony nav-cores. High Command authorizes an immediate retaliatory deep strike → **Mission 02A: *Operation Starfall*** *(Offensive Depot Raid in Tarsis Reach)*.
* **Branch B — Blind Spot (`intel_captured == false`):** You escaped via *Hyper Out*, or the raiders were destroyed/escaped before boarding. The attackers remain unmasked, and Republic Naval Intelligence must trace their logistics trail through neutral border space → **Mission 02B: *Ghost Trail*** *(Convoy Interdiction & Signals Recon in New Geneva / Eastern Trade Lane)*.

---

### 8.2 Mission 02A: *Operation Starfall* (Intel Branch)

#### 1. Strategic Context & Briefing
* **Location:** **Tarsis Reach** (`F9V` yellow-white star; `15.2 lm` hyper-limit radius; target zone: *Tarsis IV / Bastion*).
* **Intelligence Hook:** Nav-cores captured from *VHN Iron Talon* / *Black Spire* in Mission 01 reveal that Vaelor's 3rd Raider Squadron was supplied from a clandestine orbital munitions depot and drydock—**Depot 09 (*Anvil Station*)**—in high orbit above *Tarsis IV*.
* **Story-Tree Impact (`FactionData.gd`):**
  * **Primary Victory:** Destroying *Anvil Station* inflicts **`-2` Industrial Capacity** and **`-1` Economic Output** on *The Vaelor Hegemony* for the next 4 missions, starving their raiders of external missile pods.
  * **Bonus Intel Carryover:** Players who successfully boarded a cruiser in Mission 01 start with **`+10%` EW Track Quality** and pre-mapped orbital patrol lanes around *Tarsis IV*.

#### 2. Force Composition
* **Friendly Force (Task Group 14.2 — Reinforced):**
  * *RANS Warspite* (`CL-14`) — Flagship *(now carrying `1×` External Missile Pod rack for a heavy opening Time-on-Target salvo)*.
  * *RANS Spitfire* (`DD-42`) & *RANS Gallant* (`DD-47`) — Returning escorts.
  * ***RANS Spectre* (`FF-19`, New Ship Class: Scout Frigate)** — High-output passive/active sensor picket and EW jammer platform; can deploy `2×` Ghost Decoy Drones to spoof Vaelor pickets.
* **Hostile Force (Vaelor Hegemony Garrison):**
  * **Orbital Target:** ***Anvil Station*** — Unshielded orbital drydock & munitions stockpile with heavy PD railgun batteries and `2×` stationary counter-missile launchers.
  * **Inner System Picket:** `2×` Raider Fast-Attack Destroyers patrolling a predictable figure-eight orbit around *Tarsis IV*.
  * **System Defense Anchor:** ***VHN Hammerfall*** *(Dreadnought-Lite / Heavy Cruiser)* docked at *Anvil Station* with cold reactors (`T+18:00` cold-start spool-up timer once alerted).
  * **Outer Reinforcements (Timer Pressure):** *VHN Relief Squadron* (`2×` Battlecruisers) scheduled to translate at the Hyper-Limit at `T+32:00`.

#### 3. New Tactical Mechanics Introduced
1. **Stealth Translation & Emission Discipline (EMCON):**
   * Task Group 14.2 translates across the `15.2 lm` hyper-limit on **Passive Sensors** only.
   * Players must coast along a low-thrust ballistic trajectory (or slingshot past *Tarsis IV*'s gravity well) to stay inside the pickets' sensor noise floor until within optimal missile range. Activating **Active Radar** early gives crystal-clear targeting—but immediately triggers *VHN Hammerfall*'s reactor cold-start alarm.
2. **Time-on-Target (ToT) Pod Salvo:**
   * Introduces *RANS Warspite*'s external Missile Pods via **TACTICAL**, allowing the player to ripple-fire a staggered salvo so both pod missiles and internal broadside missiles arrive simultaneously to overwhelm *Anvil Station*'s PD grid.
3. **Ghost Decoy Drones (EW Station):**
   * *RANS Spectre* can launch a decoy drone on a false vector to draw the Vaelor destroyer picket away from *Tarsis IV*.

#### 4. Timeline & Escalation Beats
* **`T+00:00` — Silent Translation:** Task Group 14.2 crosses the `15.2 lm` hyper-limit under EMCON. *Anvil Station* and *VHN Hammerfall* appear as distant light-delayed ghost tracks orbiting *Tarsis IV*.
* **`T+06:00` — Picket Sweep:** The two Vaelor destroyers cross the player's inner approach corridor. The player can slip past using *RANS Spectre*'s Ghost Drone, ambush them quickly before they transmit a warning, or brute-force through.
* **`T+12:00` — Alarm / Reactor Spool-Up:** Once detected (or once the player opens fire), *Anvil Station* broadcasts an emergency tight-beam to the Hyper-Limit, starting the 20-minute countdown for Vaelor reinforcements while *VHN Hammerfall* begins powering up its gravity wedge and sidewalls.
* **`T+18:00` — *Hammerfall* Undocks:** If not already crippled in its slipway, *VHN Hammerfall* clears *Anvil Station* and moves to interpose its sidewalls between Task Group 14.2 and the depot.
* **`T+32:00` — Relief Squadron Translates:** Two fresh Vaelor battlecruisers enter the system at the Hyper-Limit—turning extraction into a tense race to reach the outbound Hyper-Limit before being caught in a crossfire.

#### 5. Mission Outcomes
* **Decisive Victory:** Destroy *Anvil Station* AND successfully *Hyper Out* with *RANS Warspite* intact.
* **Tactical Withdrawal:** Destroy *Anvil Station* (or cripple *VHN Hammerfall*) and escape before the Relief Squadron closes, even if an escort is lost.
* **Aborted Raid:** *Hyper Out* before destroying *Anvil Station* (no Vaelor industrial penalty; campaign branches toward a harder defensive battle in *Vespera*).
* **Defeat:** *RANS Warspite* is destroyed.

---

### 8.3 Alternate Mission 02B: *Ghost Trail* (No-Intel Branch)

#### 1. Strategic Context & Briefing
* **Location:** **New Geneva** (`G8V` star; `10.1 lm` hyper-limit radius; contested *Talos Confederacy* border system sitting between *Caledon*, *Alcyone*, and Vaelor-occupied *Oakhaven*).
* **Intelligence Hook:** With the raiders' home system still unknown, Republic Naval Intelligence tracks anomalous bulk-freighter transponder traffic passing through *New Geneva* toward *Oakhaven*. Task Group 14.2 is dispatched to inspect suspect merchant convoys, capture a live transponder core, and unmask the shadow sponsor.
* **Story-Tree Impact (`FactionData.gd`):**
  * **Primary Victory:** Capturing or scanning the rogue freighter's nav-computer unmasks *The Vaelor Hegemony* and reveals the *Tarsis Reach* supply route—re-merging into a harder version of *Operation Starfall* in Mission 03 (where Vaelor has had extra time to reinforce *Anvil Station*, giving them **`+1` Political Will**).
  * **Diplomatic Risk:** Firing on innocent *Talos* or *Kagura* (`KSDF`) merchant vessels without scanning them first incurs **`-1` Political Will** and strains neutral relations.

#### 2. Force Composition
* **Friendly Force (Task Group 14.2):**
  * *RANS Warspite* (`CL-14`) — Flagship.
  * *RANS Spitfire* (`DD-42`) & *RANS Gallant* (`DD-47`) — Escorts.
  * ***RANS Spectre* (`FF-19`, Scout Frigate)** — Equipped with high-resolution active/passive directional scanners needed to pierce spoofed civilian transponders.
* **Neutral & Hostile Contacts (High Holotank Clutter):**
  * `3×` **Civilian Merchant Convoys:**
    1. *Convoy Alpha* (*Talos* Bulk Ore Haulers) — Legitimate civilian traffic.
    2. *Convoy Beta* (*Kagura `KSDF`* High-Tech Component Freighter + `1×` *KSDF* Escort Corvette) — Neutral armed merchantmen traveling under the *Kagura Neutrality Accord*.
    3. ***Convoy Gamma*** (*"Starlight Merchant"* — Blockade Runner) — A disguised Vaelor Q-ship / munitions transport broadcasting a cloned *Talos* transponder ID.
  * **Hidden Raider Escort Wing:** `2×` Raider Fast-Attack Destroyers + `1×` Raider Battlecruiser (***VHN Shadow Fang***) lurking cold behind *New Geneva II*'s outer moon, ready to spring an ambush once *Convoy Gamma* is challenged.

#### 3. New Tactical Mechanics Introduced
1. **Close-Range Transponder Interrogation & Active Ping (EW + FLAG COMMS):**
   * Civilian convoys crowd the Holotank with overlapping tracks.
   * Players must maneuver *RANS Spectre* (or *Warspite*) within `4.0 lm` and execute an **Active Sensor Scan + Comms Challenge** (`FLAG COMMS`) to unmask *Convoy Gamma*'s forged transponder without provoking the neutral *Kagura* (`KSDF`) escort.
2. **Disabling Fire & Boarding Under Pressure:**
   * Unlike Mission 01's duel, destroying *Convoy Gamma* outright vaporizes its nav-core (resulting in a Partial/Pyrrhic outcome). Players must use **Targeted Energy Fire** (`<= 1.5 lm`) or precision salvos to strip its sidewalls and force a surrender, then launch *RANS Talon-1* (Marine Boarding Shuttle) while *RANS Spitfire* and *Gallant* screen off *VHN Shadow Fang*.
3. **Neutral Crossfire Rules of Engagement (ROE):**
   * If stray fire or an unguided salvo hits *Convoy Beta*, the *Kagura* (`KSDF`) corvette turns defensive and threatens diplomatic sanctions—teaching discipline with active radar and target locks.

#### 4. Timeline & Escalation Beats
* **`T+00:00` — Cluttered Approach:** Task Group 14.2 enters *New Geneva* (`10.1 lm` hyper-limit). Three distinct merchant convoys appear on passive sensors; ROE strictly forbids firing on unverified civilian hulls.
* **`T+05:00` — Kagura Challenge (`FLAG COMMS`):** *Convoy Beta*'s `KSDF` escort hails *Warspite* on open channels, warning Republic warships to keep a `2.0 lm` exclusion zone around Kagura sovereign cargo.
* **`T+10:00` — Blockade Runner Unmasked:** Once *Convoy Gamma* is scanned or hailed, it drops its civilian disguise, burns hard toward the *Oakhaven* hyper-limit, and transmits a distress burst.
* **`T+12:00` — Ambush Sprung:** *VHN Shadow Fang* and two Raider Destroyers ignite drives from behind *New Geneva II*'s moon on an intercept vector to cover *Convoy Gamma*'s escape.
* **`T+22:00` — Hyper-Limit Deadline:** If *Convoy Gamma* is not disabled/boarded before reaching the *Oakhaven* hyper-limit, it jumps out with the nav-core.

#### 5. Mission Outcomes
* **Decisive Victory:** Disable and board *Convoy Gamma* to capture the nav-core AND drive off/destroy *VHN Shadow Fang* with zero neutral casualties *(unlocks Operation Starfall for Mission 03 with full intel)*.
* **Tactical Victory (Partial Intel):** Destroy *Convoy Gamma* and defeat the ambush wing; salvaged wreckage confirms Vaelor origin, though *Tarsis Reach* coordinates take longer to triangulate.
* **Failed Interdiction:** *Convoy Gamma* escapes to *Oakhaven*, or Task Group 14.2 is forced to *Hyper Out* *(Vaelor launches a surprise offensive into Vespera in Mission 03)*.
* **Defeat:** *RANS Warspite* is destroyed.

---

### 8.4 Act II Opening Story Event: *The Fall of the Armistice Line* (Veridian — Prelude to Mission 03)
* **Location:** **Veridian** (`G4V` star; `12.2 lm` hyper-limit radius; neutral buffer republic between *New Geneva* and Vaelor-occupied *Oakhaven*, guaranteed under the Alcyone *Veridian Charter*).
* **Trigger & Presentation (`scenes/story_event_veridian.tscn`):** Triggers automatically upon completing **Mission 02A: *Operation Starfall*** (unlocking **Mission 03** and flipping Veridian to *VHN Occupied* on the Sector Map; remains replayable from Veridian). Framed as an **RNI Tactical Playback** compiled from the escaping courier destroyer's black-box, synchronizing an animated **Veridian System Holotank**, a **3D Optical Recon Feed** (featuring the custom Aegis Star-Fort **ODS Ironwatch**), and **14 voiced radio transmissions** (`veridian_01..14.mp3`).
* **Plot & 6-Act Sequence:**
  1. **Act I — Routine Picket Duty:** Two Republic of Alcyone picket task forces—**TF-Alpha** stationed near **ODS Ironwatch** and **TF-Beta** patrolling near the **New Geneva jump gate**—maintain standard rotation. Each task force comprises `1` Battlecruiser, `4` Light Battlecruisers, and `8` Destroyers.
  2. **Act II — Mid-System Pincer & Courier Breakout:** Massive gravitic spikes erupt in the **northern and southern middle** of the system as two Vaelor Hegemony battle fleets hyper in, bypassing both jump gates to launch a pincer against Veridian's homeworld **Linden**. Each Hegemony force matches `2` Battleships, `4` Battlecruisers, `4` Light Battlecruisers, and `12` Destroyers, tailed by `8` unmatched heavy signatures (initially assessed as possible supply ships). The southern force vectors on **ODS Ironwatch** and **TF-Alpha**; the northern force drives directly toward **Linden**. While Ironwatch and TF-Alpha brace against overwhelming odds, **TF-Beta** plots a desperate intercept against the northern pincer to inflict maximum damage while detaching one courier destroyer (*RANS Vanguard*) at max burn for the New Geneva jump gate to warn Alcyone.
  3. **Act III — The Standoff Missile Shock:** Long before either Hegemony task force enters Republic or Ironwatch maximum missile range, both enemy fleets unleash massive waves of **two-stage Vaelor *Scythe* standoff missiles**. Caught completely out of counter-fire reach, the defenders watch second-stage ignitions streak toward them across the void.
  4. **Act IV — Desperate PDS Defense & Fighting Withdrawal:** Both Republic task forces and ODS Ironwatch fight for survival with counter-missiles and blazing PDS railgun screens without being able to land a single return strike:
     * *Ironwatch Front:* Reduced to only `1` Battlecruiser and `3` Destroyers with **ODS Ironwatch** crippled and its missile batteries knocked offline, TF-Alpha's commander orders emergency **Hyper Out** to save remaining crews.
     * *New Geneva Intercept Front:* After losing its Battlecruiser, `2` Light Cruisers, and `4` Destroyers before even closing to firing range, TF-Beta also opts to **Hyper Out** to avoid further senseless losses. Meanwhile, *RANS Vanguard* clears the New Geneva jump gate with the telemetry black-box.
  5. **Act V — The Ultimatum & Capitulation:** With orbital defenses silenced and Republic escorts driven off, Vaelor battleships converge over **Linden** and broadcast an open-channel ultimatum: unconditional surrender, or the complete destruction of all orbital installations and orbital bombardment of military sites on Linden. Left with no options, Port Valen capitulates and stands down.
  6. **Act VI — Occupation:** The `8` unmatched trailing signatures unmask as **Vaelor *Dominion*-class LHA Assault Carriers**, launching waves of assault landing shuttles to occupy **Linden** and the Oakhaven-facing orbital defense station.
* **Strategic Impact:** Shatters the *Veridian Charter*, exposes Vaelor's operational deployment of two-stage standoff *Scythe* missiles and LHA planetary assault fleets, flips Veridian to **VHN Occupied**, and opens **Mission 03**.

### 8.5 Mission 03: *Operation Glaive* (Act II Opening — Implemented)
* **Launch System & Theater:** Launches from **Vespera** (`vespera`) on the Sector Map; Task Group 14.2 infiltrates **Veridian** via hyperspace directly near the **New Geneva jump gate** (`DESTROY_AND_HYPER_OUT` victory rule).
* **Political & Strategic Backdrop:**
  * Following the heavy losses and abandonment of Veridian space, the Republic of Alcyone files an official pledge for intervention with the **United Star Federation (`USFN`)** over Vaelor's unlawful breach of the armistice.
  * Intelligence intercepts Vaelor's bogus counter-claim to the USF alleging Alcyone abused its power in Veridian and forced Hegemony intervention. While utter nonsense, the diplomatic mills of the USF grind slowly—no outside help will arrive in time.
  * Telemetry recovered by Veridian survivors confirms the Hegemony's new two-stage *Scythe* strike missile far outreaches standard Republic armament. In response, **Dr. Henrik Lindqvist** (Alcyone Navy R&D / BuWeaps) reveals their covert two-stage prototype—the **RANS-M3 *Glaive*** (`10.2 lm` standoff range)—cobbled together in emergency limited quantities for a live combat trial.
* **Force Composition:**
  * **Friendly Task Force (6 ships, armed with prototype *Glaive* missiles):** Task Group 14.2 (*RANS Warspite*, *RANS Spitfire*, *RANS Gallant*) reinforced in Vespera by light battlecruiser ***RANS Valiant*** and destroyers ***RANS Halcyon*** and ***RANS Defiant*** (2 CL/BC + 4 DD). Prototype Glaive salvo stock carries forward from Mission 02A (`6` salvos if *Anvil Station* was destroyed, `2` salvos if Operation Starfall was aborted).
  * **Primary Objective:** **Gate Bastion Construction (ODP-NG)** — a Vaelor orbital defense fortress under construction at the Veridian -> New Geneva jump gate (hybrid 3D model combining PBR `ods_ironwatch.glb` core with procedural construction gantries, girders, hazard beacons, welding arcs, and 8 flush-mounted heavy Vaelor PDS turrets).
  * **Protecting Hegemony Task Force (10 warships + Main Fleet Timer):** `1` Heavy Battlecruiser (*VHN Sovereign*), `3` Light Battlecruisers (*VHN Ironclaw*, *VHN Duskblade*, *VHN Redoubt*), and `6` Destroyers, with overwhelming Veridian main-fleet reinforcements inbound at `T+25:00`.
* **Full-Motion Subspace Briefings & Debriefings:**
  * **Briefing (`assets/video/briefing_m03.ogv`, `01:40`):** 7-segment lip-synced multi-speaker relay featuring **Admiral Alistair Vance**, **Commander Clara Thorne**, and **Dr. Henrik Lindqvist** with dynamic speaker nameplates and synced subtitles.
  * **Victory Debrief (`assets/video/victory_m03.ogv`, `00:29`):** Dr. Lindqvist and Admiral Vance confirm the Glaive combat telemetry, authorize full-scale fleet mass production, and note the New Geneva gate remains open.
  * **Withdrawal Debrief (`assets/video/aborted_m03.ogv`, `00:15`):** Admiral Vance acknowledges preserving the task force and partial telemetry while warning that the bastion survived, the New Geneva gate will close, and the fleet retrofit is delayed.
* **Fail-Forward Campaign Consequences (`CampaignState`):**
  * **Decisive Victory (`bastion_destroyed = true` + Hyper Out):** Sets `m03_glaive_validated = true`, `m03_bastion_survived = false`; applies `+1 RANS Political Will`, `-1 VHN Industry`; unlocks full fleet-wide Glaive retrofit for Mission 04.
  * **Tactical Withdrawal (`ESCAPED` before destroying Gate Bastion):** Sets `m03_bastion_survived = true`, `m03_glaive_validated = false`; applies `+1 VHN Political Will`, `-1 RANS Political Will`; seals the New Geneva jump gate and delays full Glaive retrofit in Mission 04.

### 8.6 Mission 04: *Operation Lifeline* (Act II Convoy Escort — Implemented)
* **Launch System & Theater:** Launches from **Caledon** (`caledon`) on the Sector Map; tactical engagement unfolds in **New Geneva** along the **Caledon Jump Gate → Vespera Jump Gate** corridor (`ESCORT_CONVOY` victory rule).
* **Strategic Backdrop:** Caledon agrees to supply Alcyone with the precision electronics needed by Vespera's orbital factories to mass-produce the *RANS-M3 Glaive*. RNI listening posts in New Geneva detect passive gravitic ghosts along the transit corridor, indicating a Hegemony attempt to choke off the supply line.
* **Force Composition:**
  * **Friendly Task Force 14.2 (6 warships, Glaive-armed, RAF 5-finger V-echelon):** *RANS Warspite* (`CL-14`), *RANS Valiant* (`BC-18`), and destroyers *Spitfire*, *Gallant*, *Defiant*, and *Halcyon* (`6` Glaive salvos if `m03_glaive_validated`, `4` if delayed).
  * **Protected Merchant Convoy (6 Talos Bulk Super-Freighters):** *MV Caledon Star*, *MV Highlands Pride*, *MV Starlight Loom*, *MV Talos Venture*, *MV Geneva Belle*, and *MV Boreas Runner* (`160 HP / 90 SW`, `48.0`-unit 3D super-freighter scale in a wide 6-lane staggered formation) burning steadily toward the Vespera Jump Gate (`~18–20` min transit).
  * **Hidden Hegemony Ambush Force (8 warships in 2 flanking pincers):** **4 × 2-stage Scythe-armed `vhn_hammerfall_bc`** (*VHN Ironclad*, *VHN Stormbreaker*, *VHN Blackspire*, *VHN Obsidian*; raid loadout `6` tubes / `3` Scythe salvos / `36s` reload / `2` CM salvos) escorted by **4 × `vhn_raider_dd`**. All 8 raiders start dark to build opening tension (`T+00:35` ghost signal alert → `T+01:30` Pincer Alpha eastern flank → `T+03:40` Pincer Beta western flank).
* **Full-Motion Subspace Briefing & Debriefings:**
  * **Briefing (`assets/video/briefing_m04.ogv`, `00:40`):** 5-clip lip-synced Vance & Thorne relay with dynamic speaker nameplates and synced subtitles.
  * **Victory Debrief (`assets/video/victory_m04.ogv`, `00:16`):** Dr. Lindqvist & Admiral Vance confirm Vespera's Glaive factories are at full production.
  * **Partial Victory Debrief (`assets/video/partial_m04.ogv`, `00:16`):** Admiral Vance & Dr. Lindqvist assess heavy convoy losses and delayed fleet retrofits.
* **Tiered `ESCORT_CONVOY` Outcomes & Campaign Consequences (`CampaignState`):**
  * **Decisive Victory (`5–6/6` freighters extracted):** `+2 RANS Industry`, `+1 RANS R&D` — full-rate Glaive mass production.
  * **Tactical Victory (`3–4/6` freighters extracted):** `+1 RANS Industry` — Glaive assembly sustained.
  * **Partial Victory (`1–2/6` freighters extracted):** `-1 RANS Political Will` — delayed fleet-wide Glaive retrofits.
  * **Defeat (`0/6` freighters extracted or Flagship lost):** Mission failed.

### 8.7 Mission 05: *Sovereign Witness* (Act II Diplomatic Rescue — Implemented)
* **Launch System & Theater:** Anchored on **New Geneva** (`new_geneva`, unlocked upon completing Mission 04); tactical engagement unfolds inside New Geneva's `10.1 lm` hyper-limit along the **Caledon Jump Gate → Veridian Jump Gate** corridor (`RESCUE_VIP` victory rule).
* **Strategic Backdrop:** The United Star Federation (`USFN`) dispatches a small fact-finding delegation from Concordia Station to investigate the Veridian incident via New Geneva. RNI suspects Vaelor will ambush the delegation with unflagged raiders to silence the investigators and frame Alcyone. Because the USFN refuses Republic escort, Task Force 14.2 polices the corridor at treaty separation (`~2.5 lm` SW of the transit lane).
* **Force Composition & New USFN 3D PBR Assets:**
  * **Friendly Task Force 14.2 (6 warships, Glaive-armed, RAF 5-finger V-echelon):** *RANS Warspite* (`CL-14`), *RANS Valiant* (`BC-18`), and destroyers *Spitfire*, *Gallant*, *Defiant*, and *Halcyon* (`6` Glaive salvos if `m04_freighters_saved >= 3`, else `4`).
  * **USFN Fact-Finding Delegation (3 new Meshy 7.5 2K PBR hulls + custom `pd_turret_usfn.glb`):**
    * *USFN Arbiter* (`CA-01`, `usfn_patrol_cruiser` — *Sovereign Monolith*, 4 × `pd_turret_usfn.glb`): destroyed in the scripted `T+01:10` opening ambush before TF 14.2 can intervene.
    * *USFN Valour* (`DD-11`, `usfn_destroyer` — *Bastion Escort*, 2 × `pd_turret_usfn.glb`): autonomous Federal escort (isolated from TF 14.2 comms/fire control).
    * *USFN Herald* (`PKT-07`, `usfn_fast_picket` — *Needle Dart*, strictly **unarmed**: 0 strike tubes, 0 CM tubes, 0 PDS turrets): VIP courier carrying the Veridian investigators (`125 HP / 105 SW`, `0.118c`, `72,000 m/s²`, `15%` courier ECM).
  * **Anonymous / Unflagged False-Flag Raiders (6 warships, `UNIDENTIFIED` / `true_faction_id = "VHN"`, hidden until `T+01:10`):**
    * **Pursuit Wing (NE):** `1` × `vhn_raider_bc` + `3` × `vhn_raider_dd` (`2` Iron Pike salvos remaining after the *Arbiter* ambush, `240s` reload, AI prioritizes `PKT` targets).
    * **Blocking Wing (SE):** `2` × Scythe-armed `vhn_hammerfall_bc` (`4` tubes, `2` salvos each) screening TF 14.2.
* **Scripted Audio & Tactical Beats:**
  * **`T+00:20` — USFN Treaty Hail (`usfn_arbiter_hail.mp3`):** Spoken radio hail + callout banner from *USFN Arbiter* ordering TF 14.2 to maintain treaty separation.
  * **`T+01:10` — False-Flag Ambush & Mayday (`usfn_herald_mayday.mp3`):** Raiders unmask, *USFN Arbiter* is destroyed, *USFN Herald* broadcasts an emergency Mayday and breaks radially outward to the **`USFN HERALD HYPER-LIMIT ESCAPE`** beacon (revealed only after the Mayday, positioned dead-center on New Geneva's `10.1 lm` hyper-limit ring).
  * **Player Counterplay:** Right-click anywhere on the Tactical Holotank to plot custom navigation waypoints before enemies appear; close NNE to screen *Herald* with Sparrow Counter-Missiles (`3.2 lm` range) while split-firing Glaive salvos to neutralize the NE Pursuit Wing before their second wave.
* **Full-Motion Subspace Briefing & Debriefing:**
  * **Briefing (`assets/video/briefing_m05.ogv`, `00:29`):** 3-clip captain-agnostic Vance & Thorne briefing with synced subtitles.
  * **Victory Debrief (`assets/video/victory_m05.ogv`, `00:17`):** 2-clip Admiral Vance debrief confirming the Federal investigators' escape and hoping Concordia wakes up to the truth.
* **Outcomes & Campaign Consequences (`CampaignState`):**
  * **Decisive Victory (*Herald* escapes + Marine boarding of a surrendered raider):** `m05_picket_escaped = true`, `m05_false_flag_proven = true` → `+3 USFN Political Will`, `+1 RANS Political Will`.
  * **Victory (*Herald* escapes to hyper):** `m05_picket_escaped = true` → `+2 USFN Political Will`, `+1 RANS Political Will`.
  * **Defeat (*USFN Herald* destroyed or Flagship lost):** Mission failed.
* **Post-Mission 05 Story Event — *The Concordia Hearing* (`scenes/story_event_concordia.tscn`):**
  * Automatically triggers when returning to the Sector Map after Mission 05 victory (`concordia_event_pending`) and remains replayable from **Concordia Station** (`concordia`).
  * Plays a stitched 60-second 16:9 full-motion Interstellar Assembly broadcast branching on `m05_false_flag_proven`: `assets/video/story_concordia_evidence.ogv` (hard proof via Marine-captured nav-cores) vs. `assets/video/story_concordia_suspicion.ogv` (*USFN Herald* survivor testimony & telemetry).
  * **4-Act Flow:** (1) **High Speaker Julian Mercer** details the New Geneva ambush from the USF perspective; (2) **Ambassador Elena Rostova** presents Alcyone's case (hard proof or strong suspicion) and demands sanctions; (3) **Legate Damien Korr** denies Vaelor involvement and accuses Alcyone of fabricating the incident; (4) the Assembly votes **down sanctions** out of fear of open intergalactic war, issuing only a non-binding **peace treaty recommendation** to Alcyone and Vaelor.

### 8.8 Mission 06: *Twilight Envoy* (Act II Diplomatic Escort & LAC Swarm — Implemented)
* **Launch System & Theater:** Anchored on **Cinder** (`cinder`, unlocked upon completing Mission 05 / *The Concordia Hearing*); tactical engagement unfolds inside Cinder's razor-thin **`4.6 lm` M1V red-dwarf hyper-limit** along the **New Geneva Jump Vector → Cinder I (Ashfall)** orbital approach (`ESCORT_AND_ELIMINATE` victory rule).
* **Strategic Backdrop:** While the Concordia-recommended peace talks drag on and Vaelor refuses to vacate Veridian, the Republic races to retrofit its main fleet with *RANS-M3 Glaive* missiles. In **Cinder**, the militant pro-Vaelor right-wing faction (**Brotherhood of Ashfall**) is pushing Cinder to join the Hegemony, while the elected majority led by **Governor Tarek Solis** seeks an alliance with Alcyone—and with it, access to Ashfall's rare-earth sensor superconductor mines.
* **Force Composition:**
  * **Friendly Task Force 14.2 (Lean 3-Ship Core, Glaive-armed) + Diplomatic Fast Picket:**
    * *RANS Warspite* (`CL-14`, Flagship — Glaive-armed, `8` salvos / `6` CMs), *RANS Spitfire* (`DD-42`), *RANS Gallant* (`DD-47`).
    * ***RANS Mercury* (`PKT-04`, `rans_fast_picket` — Unarmed Diplomatic VIP):** Carries Alcyone's diplomatic delegation (`140 HP / 120 SW`, `0.25` ECM, `0` offensive/CM tubes) burning steadily toward **Cinder I (Ashfall)** parking orbit.
  * **Hostile Force — Brotherhood of Ashfall (Cinder Militant Right-Wing):**
    * **10 × *Ash-Wasp* Cinder Defense LACs (`tdf_lac`, New `LAC` Hull Class):** `22 HP`, `20 SW`, `820 G` extreme acceleration, `0.45 lm` passive stealth when running dark, armed with `1` external rack (`2` *Frontier-III* missiles) + light close-range lasers, no FTL drive. Deployed across 3 escalating waves: **Flight Alpha** (`3` LACs, `T+01:05` forward bait), **Flights Beta & Gamma** (`3` North + `2` South stealth pincer, `T+04:20`), and **Hunter Flight** (`2` LACs, `T+08:30`).
    * ***BNS Furnace Queen* (`bns_lac_tender` — Mandatory Target):** Disguised Brotherhood Auxiliary LAC Tender (`115 HP / 80 SW`, `3` tubes × `2` salvos *Viper-X*, `1` CM salvo) unmasking behind Ashfall's twilight terminator at `T+08:30`. Must be **destroyed or forced to surrender/boarded** alongside *Mercury*'s safe arrival in Ashfall orbit.
* **Scripted Audio & Governor Solis Cameo:**
  * **`T+00:25` — Ashfall Governor Hail:** **Governor Tarek Solis** welcomes *RANS Mercury*, warns that the Brotherhood of Ashfall hijacked orbital LAC hangars, and urges TF 14.2 to clear the corridor.
  * **Victory Debrief Cameo:** Governor Solis greets *RANS Mercury* in Ashfall parking orbit and signs the **Cinder–Alcyone Defense & Superconductor Accord** (with bonus condemnation if *BNS Furnace Queen* was boarded to capture Vaelor covert arms manifests).
* **Outcomes & Campaign Consequences (`CampaignState`):**
  * **Decisive Victory (*RANS Mercury* reaches Ashfall orbit + *BNS Furnace Queen* boarded):** `m06_mercury_arrived = true`, `m06_tender_neutralized = true`, `m06_tender_boarded = true` → **`+1 RANS Sensor/EW`**, **`+1 RANS Political Will`**, **`+1 TDF Political Will`** (proves Vaelor covertly armed the Brotherhood).
  * **Victory (*RANS Mercury* reaches Ashfall orbit + *BNS Furnace Queen* destroyed):** `m06_mercury_arrived = true`, `m06_tender_neutralized = true` → **`+1 RANS Sensor/EW`**, **`+1 RANS Political Will`**.
  * **Defeat (*RANS Mercury* or *RANS Warspite* destroyed):** Mission failed.
* **Post-Mission 06 Story Event — *The Coup of Ashfall* (`scenes/story_event_cinder.tscn`):**
  * Automatically triggers when returning to the Sector Map after Mission 06 victory (`cinder_event_pending`) and remains replayable from **Cinder** (`cinder`).
  * RNI tactical playback combining an animated Cinder Holotank, 3D orbital recon views, 14 voiced radio intercepts (`cinder_01..14.mp3`), and 3 lip-synced subspace videos (`cinder_loyalist_mayday.ogv`, `cinder_kaelen_liberation.ogv`, `cinder_puppet_regime.ogv`) depicting the Brotherhood coup in Caldera City, the Hegemony fleet's sudden invasion inside the `4.6 lm` hyper-limit, and the installation of a Vaelor puppet regime (`+1 VHN Industry`, `-1 TDF Political Will`), triggering the Mutual Defense Clause and unlocking **Mission 07**.

### 8.9 Mission 07: *Broken Forge* (Act II Ballistic Raid Defense & Pursuit — Implemented)
* **Launch System & Theater:** Anchored on **Vespera** (`vespera`, unlocked after *The Coup of Ashfall*); tactical engagement unfolds inside Vespera's **`9.2 lm` K1V orange-star hyper-limit** (`StarSystemData.create_vespera_system()`) guarding the Barrow's Drift jump gate and **Vespera II (Aurelia)** orbital industrial belt (`DRIVE_OUT_RAIDERS` victory rule).
* **Strategic Backdrop:** With Veridian and Cinder occupied and the USF Interstellar Assembly deadlocked, Vespera's orbital factories are Alcyone's industrial lifeline. While Admiral Vance lobbies Parliament for a wartime economy and BuWeaps races to deliver a decisive ordnance breakthrough, Task Force 14.2 patrols Vespera's southeastern jump gate against strikes from Cinder.
* **Force Composition:**
  * **Friendly Task Force 14.2 (5 Glaive-armed warships):** *RANS Warspite* (`CL-14`, `8` Glaive / `6` CM salvos), *RANS Valiant* (`CL-18`), *RANS Spitfire* (`DD-42`), *RANS Gallant* (`DD-47`), and *RANS Halcyon* (`DD-51`) (`6` Glaive / `6` CM salvos each).
  * **Vespera II (Aurelia) Orbital Industrial Belt (3 Stations):** ***Aurelia Forge-1*** (Orbital Foundry), ***Glaive Assembly Ring-2*** (Ordnance Plant), and ***Tartarus Ore Refinery-3*** (Alloy Plant).
  * **Hostile Force — Vaelor Ballistic Raid Squadron (7 warships, start dark/`OFFLINE`, armed with two-stage *VHN-M2 Scythe* missiles):** *VHN Nightblade* (Raider BC Flagship), *VHN Ashrend* (Raider BC), *VHN Ironfang* (Hammerfall Rearguard BC), and `4` destroyers (*VHN Shadow-1..4*, with *Shadow-3/4* screening *Ironfang*'s rearguard).
* **Scripted Audio, Visible Orbital Salvos & Tactical Beats:**
  * **`T+00:20` — Vespera Control Hail (`vespera_control_hail.mp3`):** Routine jump-gate patrol check-in from Aurelia orbital control.
  * **`T+01:30` — Cold-Coast Ballistic Unmasking (`m07_ballistic_unmask.mp3`):** The 7 raiders drop stealth `5.9 lm` north of Aurelia, immediately launching **7 live *Scythe* salvos** visible on the Holotank toward all three orbital factories before burning northeast for the hyper-limit while *VHN Ironfang* and *Shadow-3/4* fight a rearguard action.
  * **`T+02:02` – `T+04:52` — Orbital Factory Maydays & Loss:** *Aurelia Forge-1* broadcasts an emergency Mayday (`vespera_factory_mayday.mp3`), followed by expressive factory-loss voice reports (`m07_factory_1_lost.mp3`, `m07_factory_2_lost.mp3`, `m07_factory_3_lost.mp3`) as the ballistic *Scythe* strike overwhelms all three plants—turning the engagement into a desperate high-G pursuit to punish the fleeing raiders before they escape to hyper.
* **Full-Motion Subspace Briefing & Debriefing:**
  * **Briefing (`assets/video/briefing_m07.ogv`):** Admiral Alistair Vance details the USF deadlock, Parliament's war-economy debate, and Vespera's patrol orders.
  * **Debrief (`assets/video/victory_m07.ogv`):** Admiral Vance assesses the ruin of Aurelia's factories, the uproar in the House of Commons, and the Republic's urgent reliance on R&D's breakthrough.
* **Tiered `DRIVE_OUT_RAIDERS` Outcomes & Campaign Consequences (`CampaignState.record_mission_07_result()`):**
  * **Bitter Victory — Heavy Retribution (`>= 4/7` raiders neutralized before hyper):** `m07_heavy_retribution = true` → **`-2 RANS Industry`**, **`-1 RANS Political Will`**, **`-1 VHN Political Will`** (proves to the Commons that the Republic still has teeth; unlocks Mission 08).
  * **Pyrrhic Victory (`PARTIAL_VICTORY` — `< 4/7` raiders neutralized, intruders driven out):** `m07_heavy_retribution = false` → **`-2 RANS Industry`**, **`-2 RANS Political Will`** (Alcyone stands on the brink of surrender; unlocks Mission 08).
  * **Defeat:** *RANS Warspite* is destroyed.

### 8.10 Mission 08: *The Defense of New Geneva* (Act II Climax — Joint Task Force Fleet Defense — Implemented)
* **Launch System & Theater:** Anchored on **New Geneva** (`new_geneva`, unlocked after Mission 07); tactical engagement unfolds inside New Geneva's **`10.1 lm` hyper-limit** along the Veridian hyper-boundary defending **New Geneva II (Concord)** (`DEFEND_SYSTEM_INVASION` victory rule, `1.2 lm` orbital breach radius).
* **Strategic Backdrop:** Alcyone Intelligence intercepts Vaelor's operational plan to seize New Geneva next—severing the Republic's supply lifeline to Caledon and forcing a truce while the Hegemony cements its hold on Veridian and Cinder. With relief forces covering Vespera, Task Force 14.2 deploys alongside sister **Task Force 14.4** to shatter the invasion before Vaelor troopships reach New Geneva II.
* **Force Composition (10 Friendly Warships vs. 9 Vaelor Invasion Vessels):**
  * **Task Force 14.2 (5 Glaive-armed warships, `10.2 lm` standoff):** *RANS Warspite* (`CL-14`), *RANS Valiant* (`CL-18`), *RANS Spitfire* (`DD-42`), *RANS Gallant* (`DD-47`), and *RANS Halcyon* (`DD-51`).
  * **Sister Task Force 14.4 (5 Starlance-only warships, `7.5 lm`, `ALLIED_TASK_FORCE` AI):** ***RANS Sovereign* (`CL-21`, TF 14.4 Flagship)**, *RANS Defiant* (`CL-24`), *RANS Tempest* (`DD-58`), *RANS Sentinel* (`DD-61`), and *RANS Corsair* (`DD-64`) — restricted to single-stage *Mk-14 Starlance* missiles following the destruction of Vespera's Glaive factories.
  * **Vaelor Two-Pronged Invasion Fleet (9 warships):**
    * *Northern Feint Vanguard (`T+00:40`):* *VHN Ironclad* (Hammerfall BC, Scythe), *VHN Fang-1* (Raider BC, Scythe), and *VHN Picket-1 & Picket-2* (Raider DDs, Iron Pike).
    * *Southern Assault Group (`T+02:20`):* **2 × *Dominion*-class LHA Assault Transports** (***VHN Dominion* `LHA-01`** & ***VHN Hegemon* `LHA-02`**, mandatory targets driving on New Geneva II) escorted by *VHN Bastion-1* (Hammerfall BC, Scythe) and *VHN Lancer-1 & Lancer-2* (Escort DDs).
* **Hybrid Joint Task Force Command Mechanics:**
  * Players command TF 14.2 directly while coordinating autonomous sister **TF 14.4 (*RANS Sovereign*)** via **`F2`**, clicking *Sovereign* on the Holotank, or **FLAG COMMS**: issue fleet directives (`HOLD_SECTOR`, `INTERCEPT_HOSTILES`, `PINCER_FLANK`, `SUPPORT_FLAGSHIP`), plot custom TF 14.4 Holotank waypoints, and synchronize **Joint Time-on-Target (ToT) Barrages** combining TF 14.2's *Glaives* with TF 14.4's *Starlances*.
* **Scripted Audio & Full-Motion Videos:**
  * **7 Expressive Voice Clips:** `m08_sovereign_checkin.mp3` (`T+00:15` check-in), `m08_sovereign_ack.mp3` (directive/waypoint acknowledgments), `m08_northern_feint.mp3` (`T+00:40`), `m08_dominion_invasion.mp3` (`T+02:20`), `m08_lha_down_1.mp3`, `m08_lha_down_2.mp3`, and `m08_sovereign_lost.mp3`.
  * **Full-Motion Subspace Videos:** Admiral Vance briefing (`assets/video/briefing_m08.ogv`) and victory debrief (`assets/video/victory_m08.ogv`) confirming Vaelor's encirclement strategy is broken.
* **Tiered `DEFEND_SYSTEM_INVASION` Outcomes & Campaign Consequences (`CampaignState.record_mission_08_result()`):**
  * **Decisive Victory (Invasion repelled, *RANS Sovereign* survives, `<= 2/5` TF 14.4 losses):** `m08_sovereign_survived = true` → **`+2 RANS Political Will`**, **`+2 TDF Political Will`**, **`-2 VHN Political Will`** (New Geneva held; Vaelor encirclement shattered).
  * **Costly Victory (`PARTIAL_VICTORY` — New Geneva II saved, but *Sovereign* lost or `> 2/5` TF 14.4 losses):** **`+1 RANS Political Will`**, **`-1 VHN Political Will`** (supply corridor held at heavy allied fleet cost).
  * **Defeat:** Either *Dominion*-class LHA breaches New Geneva II's `1.2 lm` orbital perimeter, or *RANS Warspite* is destroyed.

### 8.11 RNI Naval Intelligence Compendium (`NavalIntelDB` & `NavalIntelModal`)
* Reachable from the **Sector Map** header (`RNI INTEL DATABASE`) and contextually from each controlling faction's dossier (`VIEW <FACTION> SHIPS & ORDNANCE INTEL →`).
* Displays all faction hulls (`ShipData`, including the 3 new `USFN` classes with concept artwork) and weapons (`MissileData`) with concept artwork (`assets/concepts/`), a `COMPARE VS RANS` reference overlay, and a **4-tier progressive intelligence confidence model**:
  * **`CONFIRMED`:** Hard telemetry — strictly granted only for own/friendly factions (`RANS`, `CSDF`, `VSDF`; **`USFN` is explicitly excluded** — USFN hulls start `ESTIMATED`, promote to `PARTIAL` after Mission 05, and reach `CONFIRMED` only via Marine boarding), mission intelligence flags, or **Marine boarding captures** (`boarded_ship_ids` / `boarded_weapon_ids` persisted in `CampaignState`).
  * **`PARTIAL`:** Externally observable specs shown; internal specs (magazines, reload, armor, ECCM, sidewall regen) remain `???`.
  * **`ESTIMATED`:** Approximate attaché/survivor ranges (`~` values) where available, `???` elsewhere.
  * **`UNCONFIRMED`:** Redacted `???` metrics and darkened `? ? ?` concept/wireframe silhouettes (including classified BUWEAPS prototypes like *Glaive* prior to Act II).

### 8.12 Mission 09: *Operation Phoenix* (Act III Opening — Three-Pronged Liberation of Cinder — Implemented)
* **Strategic Prelude (Declaration of War & War Economy):** Following the Vaelor attack on Vespera's orbital factories and the defense of New Geneva, Alcyone formally declares war on the Vaelor Hegemony and severs all diplomatic channels. Parliament activates the **War Economy** (`war_economy_active = true`, `+2 RANS Industry`): war bonds are issued and industrial output pivots to new capital hulls, missiles, and repairing Vespera's orbitals.
* **New Character — Major General Elena Morales (`assets/portraits/elena_morales*.jpg`):** Commander of the **1st Republic Marine Expeditionary Force (RMEF)**, outfitted in heavy powered Republic Marine combat battle gear, directing the orbital station breach and Ashfall ground operations from *RANS Centurion*.
* **Launch System & Theater:** Anchored on **Cinder** (`cinder`, unlocked after the *Commissioning of RANS Dauntless* story event); unfolds inside Cinder's razor-thin **`4.6 lm` M1V red-dwarf hyper-limit** (`PLANETARY_ASSAULT_DROP` victory rule).
* **New Alcyone Marine 3D Assets (`assets/models/`, `ShipMeshBuilder`, `ShipData`, `NavalIntelDB`, `cinematic_showcase.tscn`):**
  * **Centurion-class Marine Landing Ship Carrier (`rans_lha_centurion.glb`, `42.0`u):** Armored dropship flank bays, dorsal LAC launch trench, quad stern plumes, and 4 live animated heavy Republic PDS turrets (`pd_turret_republic_heavy.glb`) replacing flattened baked turrets.
  * **Marine Atmospheric Assault Dropship (`rans_marine_dropship.glb`, `2.6`u):** Heavy armored orbital-to-surface lander with black side **`MARINES`** stencil decals and calibrated twin stern plumes.
  * **Kestrel-class Republic LAC (`rans_lac_kestrel.glb`, `4.6`u):** Carrier-borne space-superiority missile gunboat with black side **`MARINES`** stencil decals and a live dorsal Republic PDS turret (`pd_turret_republic.glb`).
* **Force Composition (Three-Pronged Assault vs. Vaelor Occupation Force):**
  * **West Vector — Task Force 14.2 (Fast Intervention Group · Player Direct Command):** Flagship ***RANS Dauntless* (`BC-22`)** (`480 G`, 12-tube *Glaive* + **Project Mirage EW penetration-aid decoys**, 6 mixed salvos; hardwired cannons replaced by 5 flush heavy PDS turrets and bow hull decal moved forward to `x = 6.2`), *RANS Warspite* (`CL-14`, 4 Mirage salvos), *RANS Spectre* (`FF-19`), *RANS Spitfire*, and *RANS Gallant*.
  * **North Vector — Task Force 16.1 ("Hammer North"):** ***RANS Centurion* (`LHA-01`, Gen. Morales)**, *RANS Valiant*, *RANS Halcyon*, and 2 *Kestrel* LACs.
  * **South Vector — Task Force 16.2 ("Hammer South"):** ***RANS Bulwark* (`LHA-02`)**, *RANS Defiant*, *RANS Sentinel*, and 2 *Kestrel* LACs.
  * **Hostiles:** Ashfall orbital defense fortress **ODP Caldera Watch** (`ods_ironwatch.glb`, Scythe + heavy PD — must be silenced so Marines can breach it) + initial VHN garrison cruisers/DDs/Ash-Wasp LACs, followed at `T+02:20` by a hidden **5-ship Vaelor Quick-Reaction Flotilla** (*VHN Ironspire* Hammerfall BC + 2 cruisers + 2 DDs) diving on *RANS Bulwark* from the East.
* **Subspace Briefing & Reusable Mid-Battle Video Event System (`bridge_ui.gd`):**
  * **Full-Motion Briefing (`assets/video/briefing_m09.ogv`):** 30s `Lavc63` Theora + Vorbis video introducing Admiral Vance's War Economy declaration and Maj. Gen. Elena Morales's Operation Phoenix brief, with synced subtitles in `SubspaceBriefingModal`.
  * **In-Battle Video Events (`MID_BATTLE_VIDEO_EVENT`):** Simulation auto-pauses cleanly to play framed in-battle video feeds (with automatic portrait/caption fallback when `.ogv` files are pending) for **Station Breach** (`m09_station_breach.ogv`, triggered when ODP Caldera Watch is silenced) and **Atmospheric Drop** (`m09_atmospheric_drop.ogv`, triggered as 4 Marine Assault Dropships launch from *Centurion* and *Bulwark* toward Ashfall).
* **Tiered `PLANETARY_ASSAULT_DROP` Outcomes (`CampaignState.record_mission_09_result()`):**
  * **Decisive Victory (ODP Caldera Watch captured + both LHAs intact):** `cinder_liberated = true` → `+1 RANS Industry`, `+2 RANS Will`, `+2 TDF Will`, `-1 VHN Industry`, `-2 VHN Will` (Cinder flips to liberated on the Sector Atlas).
  * **Costly Victory (`PARTIAL_VICTORY` — `>= 1` LHA survives to establish Ashfall beachhead):** `cinder_liberated = true` → `+1 RANS Will`, `+1 TDF Will`, `-1 VHN Will`.
  * **Defeat:** Both Marine Landing Ship Carriers (*Centurion* and *Bulwark*) are destroyed, or *RANS Dauntless* is lost.
