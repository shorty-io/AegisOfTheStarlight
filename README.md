# Aegis of the Starlight

A **Real-Time with Pause (RTwP) Newtonian Tactical Space Combat & Bridge Command Simulator** built in **Godot 4.8**.

As captain of the Republic of Alcyone, command from the flagship bridge plotting curved Newtonian intercepts on a holographic tactical tank, managing light-speed sensor delay and gravity-wedge stealth, coordinating layered counter-missile and point-defense screens, and watching live engagements unfold in an optional second-monitor 3D optical feed.

> **IP Notice:** *Aegis of the Starlight* is a strictly non-commercial, original sci-fi setting inspired by classic "Age of Sail in space" military sci-fi.

---

## Key Features

### Bridge Command & Holographic Tactical Tank
- **5 Modular Bridge Stations:** `ASTROGATOR`, `TACTICAL`, `EW`, `FLAG COMMS`, and `ENGINEERING`, each with live alert badges and status readouts.
- **Newtonian Momentum & Admiral Astrogation:** 64-bit Newtonian kinematics with curved intercept plots (`Oblique Broadside`, `High-G Direct`, `Defensive Stand-Off`), custom right-click waypoints, planetary orbital insertion, and always-available `Hyper Out` extraction.
- **Variable Time Compression:** `1x`–`100x` time compression, automatic `1x` slowdown during imminent impacts and close-range energy duels, and high-speed transit warp once space is clear.

### Directional Defenses, Stealth & Layered Missile Warfare
- **Gravity Wedges, Sidewalls & 180° Ship Roll:** Protect your hull behind port/starboard sidewalls, guard unshielded fore/aft throats against devastating **Throat Shots**, and execute 180° rolls to present a fresh sidewall when one side collapses.
- **Light-Speed Sensor Delay & Grav-Drive EMCON:** Distant contacts render as light-delayed ghost tracks with predictive uncertainty cones. Drop your gravity wedge to run dark on ballistic drift, or bring wedges online across a tense spin-up window that flares on passive sensors.
- **Two-Way Layered Defense & Salvo Profiles:** Launch `SPRINT` or stealth `COLD COAST` terminal pop-up salvos, coordinate fleet **Time-on-Target (ToT)** barrages to saturate enemy point defense, and defend with proportional-navigation counter-missiles, slewing PD railguns, and Ghost Decoy Drones.
- **Proactive Commander Doctrine:** Task individual escorts into `SCREEN`, `PICKET`, or `FLANK` stances, shift reactor power postures (`BALANCED`, `BRACE / PD`, `FLANK BURN`), repair battle-damaged missile tubes, and dispatch Marine boarding shuttles to capture intelligence from surrendered ships.

### Standalone 3D Optical Feed
- Toggleable second OS window (`3D CAM: ON/OFF`) with an automated cinema director, HDR bloom, procedural nebula skybox, PD railgun tracers, and missile-bay launch choreography.
- **Engine-Driven 3D Layout:** Both friendly and enemy 3D ship positions, headings, sidewall rolls, and adaptive camera framing are driven directly from live `CombatEngine` simulation data.

### Branching Campaign & Naval Intelligence
- **7 Playable Campaign Missions + 2 Voiced Story Events:**
  - **Mission 01 — Diplomatic Immunity** (*Caledon*): Escort diplomatic delegation; branch to 02A or 02B based on Marine boarding intel.
  - **Mission 02A — Operation Starfall** (*Tarsis Reach*): Stealth EMCON raid on Vaelor supply depot *Anvil Station*.
  - **Mission 02B — Ghost Trail** (*New Geneva*): Directional transponder interrogation with *RANS Spectre* to unmask a disguised Q-Ship under strict ROE.
  - **Mission 03 — Operation Glaive** (*Veridian*): Hit-and-run strike against the Gate Bastion with prototype Glaive missiles.
  - **Mission 04 — Operation Lifeline** (*Caledon → Vespera*): Escort a 6-freighter electronics convoy through pincer ambushes.
  - **Mission 05 — Sovereign Witness** (*New Geneva*): Protect neutral *USFN Herald* investigators from a false-flag ambush.
  - **Mission 06 — Twilight Envoy** (*Cinder*): Escort *RANS Mercury* through multi-wave LAC swarms and neutralize *BNS Furnace Queen*.
- **Commander Profiles, Persistent Sector Map & RNI Naval Intel Compendium** with 4-tier progressive ship/weapon dossiers.

---

## Architecture

The simulation core is decoupled from Godot's UI and runs deterministically in headless mode:

```
scenes/bridge_ui.tscn (scripts/bridge_ui.gd)
 ├── scripts/ui/holotank_view.gd          # 2D Holographic Tactical Tank & Star-System Map
 ├── scripts/ui/stations/*.gd             # Modular Bridge Stations (Tactical, EW, Astrogator, Flag Comms, Engineering)
 ├── scripts/bridge_session.gd            # Lightweight bridge posture & CIC callout log
 ├── scripts/cinematic_action_window.gd   # Engine-driven 3D Optical Feed (second window)
 └── scripts/combat/
      ├── combat_bridge_controller.gd     # UI-facing facade, engineering, event-to-cue/CIC translation
      ├── mission_script_runner.gd        # Data-driven trigger/action mission scripting engine
      ├── victory_evaluators.gd           # Pure win/lose rule evaluators
      ├── mission_scenario.gd             # Declarative mission OOBs, triggers & victory rules (M01–M06)
      ├── combat_engine.gd                # Deterministic Newtonian combat rules, salvos, sensors, ROE
      ├── ai_controller.gd                # Escort stances, raiders, pickets, convoys, ambushers
      ├── combat_unit.gd / combat_salvo.gd
      └── combat_constants.gd             # Shared physics, tuning & canonical event constants
```

Adding new ships, missiles, or mission scenarios (fleets, timed hails, ambush waves, reinforcements, and victory rules) is data-driven through `scripts/resources/` and `scripts/combat/mission_scenario.gd` without modifying `CombatEngine` or `CombatBridgeController`.

---

## Getting Started

### Requirements
- **Godot 4.8** (Forward+ renderer recommended for the 3D optical feed)

### Running the Game
1. Clone the repository.
2. Open `project.godot` in **Godot 4.8**.
3. Press **F5** to launch from `scenes/title_screen.tscn` (or press **F6** on `scenes/bridge_ui.tscn` or `scenes/cinematic_showcase.tscn` to jump straight into the bridge or 3D showcase).

### Running the Headless Test Suite
With `Godot_v4.8-stable_win64_console.exe` on your `PATH`, run all **17 headless test suites** with one command:

```powershell
powershell -ExecutionPolicy Bypass -File tests/run_all_tests.ps1
```

You can also filter to specific suites:

```powershell
powershell -ExecutionPolicy Bypass -File tests/run_all_tests.ps1 -Filter "test_mission_*.gd"
```

---

## Documentation
- [GDD_Aegis_of_the_Starlight.md](GDD_Aegis_of_the_Starlight.md) — Full Game Design & Technical Architecture Document
- [ROADMAP_PROGRESS.md](ROADMAP_PROGRESS.md) — Development milestones and completed phases

## License
Licensed under the [Apache License 2.0](LICENSE).
