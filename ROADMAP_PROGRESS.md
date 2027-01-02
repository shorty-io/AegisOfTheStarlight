# Aegis of the Starlight - Roadmap Progress

## Status

Working roadmap notes based on [GDD_Aegis_of_the_Starlight.md](GDD_Aegis_of_the_Starlight.md). This is a planning aid, not a locked schedule or final scope.

## Implementation checkpoint

- Added a minimal Godot project with double-precision 2D math helpers using `PackedFloat64Array`.
- Added headless tests for Newtonian movement, time-step subdivision, light delay and coordinate precision, delayed-track prediction, missile lead solutions, bounded proportional navigation, and EW hit-probability effects.
- Added a fixed-step simulation manager and bounded per-entity snapshot history with interpolation.
- Added a Mission 01 timing integration test for pre-mission history, delayed contacts, the friendly attack window, and the incoming salvo.
- Added a runnable 2D debug scene with historical Ghosts, predicted contacts and uncertainty rings, missile lead tracks, simulation status, and time controls.
- Added modular Godot `Resource` data classes (`ShipData`, `MissileData`, `MissionData`) and generalized Mission 01 bridge state from single missiles to multi-missile salvos (default 4 incoming cruiser missiles, 4 *Spitfire* counter-missiles, 2 *Gallant* strike missiles; validated up to 120 simultaneous guided missiles).
- Upgraded the bridge UI to `1920×1080` (`1.25x` canvas_items scale), refactored into a station-driven command console (`ASTROGATOR`, `TACTICAL`, `EW`, `FLAG COMMS`, `ENGINEERING`) with live status badges, collision-avoiding holotank labels with leader lines, directional missile chevrons with flight paths, unified `TG 14.2 [PD SCREEN]` indicator, and interactive hover tooltip cards.
- Added staged Mission 01 enemy AI waves (`WAVE_1`, conditional `FLANK` destroyer salvo prevented if forward wing is defeated before `T+20:00`, and `WAVE_2` at `T+24:00`), finite salvo magazines with `02:00` reload timers and live Tactical tube readouts, spoiler-free diplomatic briefing & after-action debriefing/replay overlays, Astrogator curve-following cruiser intercepts (`DIRECT`, `BROADSIDE`, `STAND-OFF`) with distinct velocity/thrust vectors and live ETAs, always-available `HYPER OUT` escape (contested normal time vs. `60x` auto-warp clear escape), *RANS Warspite* broadside salvos & close-range lasers (`<= 1.5 lm`), enemy cruiser outcomes (`DESTROYED`, `SURRENDERED`, `HYPERED_OUT`), and the **Plot Orbit: Caledon Prime** diplomatic delivery victory objective (`180x` auto-warp), and promoted `scenes/bridge_ui_mockup.tscn` to the default playable main scene in `project.godot`.
- Added enemy commander morale personalities (`CAUTIOUS`, `BALANCED`, `FANATICAL` with seeded threshold variance revealed at debriefing), Flag Comms light-speed contact hailing (personality taunts or radio silence), and **Marine Boarding & Intelligence Capture** (dispatching *RANS Talon-1* *Valkyrie* assault cutter onto surrendered battlecruisers to unmask **The Vaelor Hegemony**, granting `+10%` EW Track Quality and unlocking *Operation Starfall*).
- Upgraded the standalone **3D Optical / Drone Action Window** (`scripts/cinematic_action_window.gd`, native second-monitor `Window`) with full Meshy 2K PBR `.glb` warships (*Warspite* `CL-14`, *Spitfire* `DD-42`, *Gallant* `DD-47`, Vaelor Battlecruisers with 6 staggered exhausts, Raider Destroyers, *Valkyrie* Marine Shuttle), flush-seated articulated faction PD railgun turrets (`pd_turret_republic.glb` & `pd_turret_raider.glb`) with live 3D yaw/pitch tracking and recoil, 4 realistically-scaled missile classes (`0.92`/`0.64` units, staggered outer-hull bay launches, exact hull-surface impacts), Voronoi GLB mesh-shattered wreckage, 3-layer procedural shader planet **Caledon Prime**, 4 non-repeating camera variants per scene, procedural nebula skybox + ACES bloom, velocity speed-streaks, camera shake, RAM GLB caching + deferred startup staging, and the standalone `F6` **`scenes/cinematic_showcase.tscn`** harness.
- Added **Admiral-Level Astrogator & Target-Driven Tactical UX**: 2.8× Tactical Zoom Magnifier Inset showing light-delayed probable enemy courses alongside 3 matching intercept arcs, click-target auto-open Tactical with yellow-amber Holotank lock brackets, scannable rule-based weapon readiness cards (`0–100%`), `20x`/`50x` time compression with automatic `1x` battle & pre-intercept (`<= 6s`) slowdown, **two-way counter-missile defense** (Vaelor battlecruisers firing *Talon Cluster* `missile_raider_cm.glb` interceptors), and hostile close-range energy weapons (`<= 1.5 lm`).
- Added **Bridge CIC Immersion & Audio (`scripts/bridge_audio.gd`)**: steady low-light charcoal Battle Stations lighting with top 3px crimson alert bar, top-left visual *Warspite* Port/Hull/Starboard/PD mini-diagram, 1-line Live Bridge Officer Callout Strip, pulsing station notification badges, subtle Holotank radar sweep & vignette, authentic single-blast submarine warning klaxon (`assets/audio/klaxon_single.wav`), synthesized readiness/comms/General Quarters tones, and ambient reactor hum (`SFX: ON/MUTE`).
- Expanded the campaign design in [GDD_Aegis_of_the_Starlight.md](GDD_Aegis_of_the_Starlight.md) (§4.2–4.7, §8) with the 6-stat **`FactionData.gd`** strategic architecture, story-tree modifiers, 7 sector factions (**Republic of Alcyone `RANS`**, **Vaelor Hegemony `VHN`**, **Caledon `CSDF`**, **United Star Federation `USFN`**, **Talos Confederacy `TDF`**, **Kagura `KSDF`**, **Ashari Syndicate**), **§4.6 Dramatis Personae** cast registry (including **Commander Clara Thorne**, Japanese-heritage Chief Threat Analyst, Republic Naval Intelligence), **§4.7 Faction-Asymmetric Weapons & Hull Engineering Matrix**, and full Mission 02A/02B branching specs.
- Implemented **Persistent `CampaignState` Autoload (`scripts/campaign_state.gd`)** + **Standalone & Overlay Strategic Sector Star Map (`scenes/sector_map.tscn`, `scripts/sector_map_view.gd`)** with live story-tree stat modifiers (`(+1)/(-2)`), branching mission unlocks, `LAUNCH MISSION` / `NEW CAMPAIGN`, and full faction-asymmetric `ShipData` / `MissileData` catalogs.
- Added **Full-Motion Lip-Synced Subspace Briefings & Debriefings** (`assets/video/*.ogv`, `scripts/subspace_briefing_modal.gd`, `scripts/caledon_victory_modal.gd`):
  - Mission 01: `briefing_m01.ogv` (Admiral Vance), `victory_caledon_intel.ogv` & `victory_caledon_unid.ogv` (Station Master Fiona MacAllister & Ambassador Duncan Haldane).
  - Mission 02A: `briefing_m02a.ogv` (Admiral Vance & Commander Clara Thorne duo war-room handoff), `victory_m02a.ogv` (Decisive Victory), and `aborted_m02a.ogv` (Aborted Raid).
- Completed & committed **Mission 02A: *Operation Starfall*** (`bf38f41`):
  - New Meshy 7.5 PBR 3D models (`rans_spectre.glb` battle-worn Republic Scout Frigate with measured 4-nozzle plumes & 2 articulated PD turrets; `anvil_station.glb` Vaelor Depot 09 orbital drydock with 6 articulated Raider PD turrets).
  - True-scale **Tarsis Reach** star system atlas (`15.2 lm` hyper-limit), **EMCON stealth approach** with *RANS Spectre* Ghost Decoy Drone spoofing VHN Picket Destroyers, **VHN Hammerfall** `06:00` cold-start spool-up, **VHN Relief Squadron** `20:00` extraction timer, relative-timed enemy salvos, and `-2` VHN Industry / `-1` VHN Economy campaign impact.
- Implemented **Mission 02B: *Ghost Trail* (Work-in-Progress — Needs Refinement)**:
  - Committed 3 new Meshy 7.5 PBR 3D models (`57c01b8`): **Talos Bulk Ore Freighter** (`talos_freighter.glb`), **Kagura KSDF Escort Corvette** (`ksdf_corvette.glb` with procedural Rising-Sun Diamond insignia & `KCV-07` bow decals), and **Blockade Runner Q-Ship** (`blockade_runner_qship.glb` with hinged front container doors that toggle closed/open to reveal hidden Vaelor missile tubes & crimson optics).
  - Built **New Geneva** star system atlas (`10.1 lm` hyper-limit), 3 moving merchant convoys (*Convoy Alpha*, neutral *Convoy Beta / KSDF KCV-07*, disguised *Convoy Gamma*), `4.0 lm` *RANS Spectre* transponder interrogation & FLAG COMMS challenges, strict ROE hold (zero spoilers before unmasking), `2.0 lm` KSDF exclusion zone, Q-Ship surprise salvo + escape burn (`10:00`), multi-wave *VHN Shadow Fang* ambush, Q-Ship boarding + outbound deep-space prize escort 3D finale, and `CampaignState.record_mission_02b_result()` re-merge into reinforced Operation Starfall.
- Added **Act II Opening Story Event: *The Fall of the Armistice Line*** (`80a5a69`):
  - Dedicated RNI Tactical Playback scene (`scenes/story_event_veridian.tscn`, `scripts/story_event_veridian.gd`) combining an animated **Veridian System Tactical Holotank**, a **3D Optical Recon Feed** (360° circling PDS battle & LHA assault-lander cameras, hero close-up multistage *Scythe* booster separation, turbulent fireball/shockwave shaders, sidewall flares, and articulated PDS railgun tracer curtains), and **14 voiced radio transmissions** (`assets/audio/voices/veridian_01..14.mp3` routed through `CIC_VOX`).
  - Generated custom Meshy quad-topology 3D model for **ODS Ironwatch** (`assets/models/ods_ironwatch.glb`, *Aegis Star-Fort* design with 4 articulated heavy Republic PDS turret mounts and zero engine plumes) and wired `ShipMeshBuilder.build_ods_ironwatch()`.
  - Wired `CampaignState`, `bridge_ui_mockup.gd`, and `sector_map_view.gd` so completing **Mission 02A (*Operation Starfall*)** automatically triggers the Veridian event, flips Veridian to `VHN OCCUPIED` with replay support on the Sector Map, and unlocks **Mission 03** (verified headlessly via `tests/test_veridian_event.gd`, `EXIT=0`).
- Added **Bridge Polish, Battle Stations Gating, Tube Damage & Act I Fail-Forward Consequences** (`4697b62`):
  - Holotank faction-colored dotted missile maximum-range rings around friendly task forces, enemy counter-missile launch reporting (text + alerts), urgent two-tone gravitic sensor ping replacing the harsh klaxon, and dedicated Marine intel capture voice clip.
  - Enforced **Battle Stations gating** (Tactical fire control and Astrogator sidewall rolls require manned Battle Stations) and Mission 01 **Plot Orbit: Caledon Prime** gating (requires enemies defeated + accelerated clear-space transit pacing).
  - Added **sidewall-breach missile tube damage** (with dedicated voice clip + Engineering **Missile Tube Repair** order) and **Act I fail-forward campaign consequences** (`m02b_escaped_warning` triggering heightened-alert M02A, `m02a_depot_intact` reducing M03 Glaive allocation from 6 to 2 salvos, `m02a_hammerfall_intact`, and debrief consequence summaries).
- Completed & committed **Mission 03: *Operation Glaive*** (`fecdada`):
  - Implemented `MissionScenario.create_mission_03()` launching from **Vespera** into **Veridian** via hyperspace infiltration (`DESTROY_AND_HYPER_OUT` victory rule + `T+25:00` Veridian main-fleet reinforcements): 6 friendly ships (*Warspite*, *Spitfire*, *Gallant*, *Valiant*, *Halcyon*, *Defiant*) armed with prototype two-stage **RANS-M3 *Glaive*** (`10.2 lm`) missiles vs. **Gate Bastion Construction (ODP-NG)** and a 10-ship Hegemony escort task force (`1` BC, `3` CL, `6` DD).
  - Built hybrid 3D **Gate Bastion Construction** (`ShipMeshBuilder.build_gate_bastion_construction()`) combining `ods_ironwatch.glb` with procedural construction gantries, structural girders, amber hazard beacons, blue-white welding arcs, and 8 flush-mounted heavy Vaelor PDS turrets; fixed `_ship_glb_cache` scale-keying and 3D hostile staging (`X = 2600`) + permanent `REACTOR_BREACH` disintegration hiding.
  - Produced & wired full-motion 16:9 lip-synced subspace videos with synced subtitles and dynamic speaker nameplates: `briefing_m03.ogv` (7-clip Vance / Thorne / Dr. Henrik Lindqvist), `victory_m03.ogv` (Lindqvist + Vance), and `aborted_m03.ogv` (Vance extraction debrief).
  - Wired Mission 03 fail-forward `CampaignState` flags (`m03_bastion_survived`, `m03_glaive_validated`) and locked post-victory simulation pause/resume (`ENDED` / `DEBRIEF / EXIT`) so inspecting the holotank after winning can never strand the player in an un-exitable simulation.
- Added **RNI Naval Intelligence Compendium** (`scripts/resources/naval_intel_db.gd`, `scripts/naval_intel_modal.gd`, `tests/test_naval_intel.gd`):
  - Reachable from the Sector Map header (`RNI INTEL DATABASE`) and contextual Controlling Faction dossier links; displays faction ships & weapons with concept artwork, search, faction filter tabs, and `COMPARE VS RANS` baseline markers.
  - Implements a strict **4-tier fog-of-war model** (`UNCONFIRMED` `???`, `ESTIMATED` `~ranges`, `PARTIAL`, `CONFIRMED`): hard facts are restricted to own/friendly factions (`RANS`, `CSDF`, `VSDF` — `USFN` explicitly excluded), mission flags, and **Marine boarding captures** persisted in `CampaignState` (`boarded_ship_ids` / `boarded_weapon_ids`). Corrected *Mk-14 Starlance* to single-stage (`drive_stages = 1`).
- Completed **Mission 04: *Operation Lifeline*** (`MissionScenario.create_mission_04()`, `tests/test_mission_04.gd`):
  - Anchored on **Caledon** in the Sector Map, deploying into **New Geneva** (Caledon Jump Gate → Vespera Jump Gate) with Glaive-equipped Task Force 14.2 (6 ships in **RAF 5-finger V-echelon** in both 2D & 3D) escorting **6 super-freighter Talos merchants** (`48.0`-unit 3D scale, wide 6-lane staggered convoy) against **8 hidden VHN raiders** (4 × 2-stage Scythe-armed `vhn_hammerfall_bc` + 4 × `vhn_raider_dd` across two flanking ambush pincers with a 90s opening tension buildup).
  - Implemented waypoint-guided `CONVOY_TRANSIT` AI, `ESCORT_CONVOY` tiered victory rules (`5–6` Decisive Victory, `3–4` Tactical Victory, `1–2` Partial Victory, `0` Defeat), Holotank Vespera Jump Gate marker + live convoy HUD, and `CampaignState.record_mission_04_result()`.
  - Produced & wired full-motion 16:9 lip-synced subspace videos (`Lavc63 libtheora` / `44.1 kHz` Vorbis, zero decode errors): `briefing_m04.ogv` (5-clip Vance & Thorne), `victory_m04.ogv` (Lindqvist & Vance), and `partial_m04.ogv` (Vance & Lindqvist), plus `Ctrl+Shift+1` / `Ctrl+Shift+2` dev shortcuts for M03 & M04.
- Bridge, Video & Navigation Polish:
  - Fixed `HYPER_OUT` in `CombatBridgeController.issue_hyper_out()` to always burn radially outward past the system hyper-limit (preventing Mission 03 stall/southward burn) and added live **Hyper-Limit ETA** on the Holotank, Astrogator status, and Hyper-Out button.
  - Fixed debriefing `REPLAY MISSION` order-of-operations bug, guarded legacy `_mission_state` refreshers in engine mode (fixing Mission 02A `Unknown contact ID: anvil_station`), and wrapped Admiral Kaelen's Veridian ultimatum video in an `AspectRatioContainer` with live native aspect-ratio sync.
  - Wired **right-click custom navigation waypoint plotting** anywhere on the Tactical Holotank (with dashed gold nav vector, diamond marker, distance, and live ETA) so players can freely pre-position Task Force 14.2 before hostile contacts unmask.
- Completed **Mission 05: *Sovereign Witness*** (`MissionScenario.create_mission_05()`, `tests/test_mission_05.gd`):
  - Generated 4 new Meshy 7.5 2K PBR 3D assets + concept artwork: **`usfn_patrol_cruiser.glb`** (*Sovereign Monolith* `CA`, 4 × custom USFN turrets), **`usfn_destroyer.glb`** (*Bastion Escort* `DD`, 2 × custom USFN turrets), **`usfn_fast_picket.glb`** (*Needle Dart* `PKT`, strictly unarmed, 0 turrets), and **`pd_turret_usfn.glb`** (USFN quad-barrel PDS railgun turret). Added all 3 USFN hulls to `ShipData` and `NavalIntelDB` (`ESTIMATED` at start → `PARTIAL` post-M05, never auto-`CONFIRMED`).
  - Implemented `RESCUE_VIP` mission loop inside New Geneva's `10.1 lm` hyper-limit: `T+00:20` spoken radio hail from *USFN Arbiter* (`usfn_arbiter_hail.mp3`), `T+01:10` false-flag ambush destroying *Arbiter* and triggering *USFN Herald*'s spoken Mayday (`usfn_herald_mayday.mp3`) + dynamically revealed **`USFN HERALD HYPER-LIMIT ESCAPE`** beacon sitting directly on the `10.1 lm` boundary, `4` NE Pursuit Raiders + `2` SE Scythe Blocking BCs, strict faction isolation of *USFN Valour* from TF 14.2 comms/fire control, and `CampaignState.record_mission_05_result()` (`+2` USFN Will, `+3` with Marine boarding proof).
  - Produced & wired captain-agnostic full-motion 16:9 lip-synced subspace videos (`Lavc63 libtheora`, zero decode errors): `briefing_m05.ogv` (3-clip Vance & Thorne) and `victory_m05.ogv` (2-clip Vance), plus `Ctrl+Shift+1` / `Ctrl+Shift+2` dev shortcuts.
  - Calibrated difficulty via multi-seed headless simulations (`IDLE` / `IGNORE_PURSUIT`: `0/3` wins; active split-fire + CM screening: `5/5` wins with *Herald* escaping at `10–125 HP`).
- Added **Post-Mission 05 Story Event: *The Concordia Hearing*** (`scenes/story_event_concordia.tscn`, `scripts/story_event_concordia.gd`, `tests/test_concordia_event.gd`):
  - Generated 16:9 Concordia Assembly portraits (`speaker_mercer.jpg`, `ambassador_rostova.jpg`, `legate_korr.jpg`) and 5 lip-synced video clips via `gemini-omni-1.2-flash`, stitched & encoded into two `960×540` `24 fps` Theora + `44.1 kHz` Vorbis event videos: `assets/video/story_concordia_evidence.ogv` (`m05_false_flag_proven == true`) and `assets/video/story_concordia_suspicion.ogv` (`m05_false_flag_proven == false`).
  - Wired `CampaignState` (`concordia_event_pending`, `concordia_event_seen`, `story_concordia` anchored on `concordia`) and `bridge_ui_mockup.gd` so Mission 05 victory automatically transitions into the Concordia Assembly broadcast before the Sector Map and remains replayable from Concordia Station.
- Added **Mission 06: *Twilight Envoy*** (`MissionScenario.create_mission_06()`, `StarSystemData.create_cinder_system()`, `tests/test_mission_06.gd`):
  - Anchored on **Cinder** (`cinder`, unlocked after *The Concordia Hearing*), set inside Cinder's razor-thin **`4.6 lm` M1V red-dwarf hyper-limit** along the New Geneva → **Cinder I (Ashfall)** orbital approach (`ESCORT_AND_ELIMINATE` victory rule).
  - Lean **3-ship Glaive-equipped Task Force 14.2** (*Warspite*, *Spitfire*, *Gallant*, `8` Glaive / `6` CM salvos each) escorting unarmed Republic diplomatic picket ***RANS Mercury* (`PKT-04`)** against **10 Brotherhood of Ashfall *Ash-Wasp* LACs** (`tdf_lac`, `1` *Frontier-III* salvo each) across 3 stealth waves and the mandatory target ***BNS Furnace Queen*** (`bns_lac_tender`). Calibrated via multi-seed headless sim (`IDLE`: `0/3` wins; `ACTIVE PLAY`: `3/3` wins using `16/24` strikes & `12–15/18` CMs).
  - Added **Governor Tarek Solis** cameo portrait (`assets/portraits/governor_solis.jpg`), in-mission `T+00:25` welcome hail, Ashfall Victory Debrief cameo (`CaledonVictoryModal.start_twilight_debrief_call()`), `ShipData`/`NavalIntelDB`/`ShipMeshBuilder` support for `rans_fast_picket`, `tdf_lac`, and `bns_lac_tender`, and `CampaignState.record_mission_06_result()`.
- Added **Post-Mission 06 Story Event: *The Coup of Ashfall*** (`1db588f`, `scenes/story_event_cinder.tscn`, `scripts/story_event_cinder.gd`, `tests/test_cinder_event.gd`):
  - Dedicated RNI tactical playback combining an animated Cinder Holotank, 3D orbital recon views, 14 voiced radio intercepts (`assets/audio/voices/cinder_01..14.mp3`), Deputy Governor Seris portrait, and 3 lip-synced subspace videos (`cinder_loyalist_mayday.ogv`, `cinder_kaelen_liberation.ogv`, `cinder_puppet_regime.ogv`).
  - Wired `CampaignState` (`cinder_event_pending`, `cinder_event_seen`, `story_cinder` anchored on `cinder`) to apply `+1 VHN Industry` / `-1 TDF Political Will`, trigger the Mutual Defense Clause, and unlock **Mission 07**.
- Completed & committed **Mission 07: *Broken Forge*** (`6800072`, `MissionScenario.create_mission_07()`, `StarSystemData.create_vespera_system()`, `tests/test_mission_07.gd`):
  - Anchored on **Vespera** (`vespera`, `9.2 lm` K1V orange-star hyper-limit) with **5 Glaive-armed TF 14.2 warships** (*Warspite*, *Valiant*, *Spitfire*, *Gallant*, *Halcyon*) patrolling the Barrow's Drift jump gate while defending **3 Vespera II (Aurelia) orbital factories** (*Aurelia Forge-1*, *Glaive Assembly Ring-2*, *Tartarus Ore Refinery-3*) against **7 dark ballistic *Scythe*-armed Vaelor raiders** (*VHN Nightblade*, *Ashrend*, *Ironfang*, *Shadow-1..4*).
  - Implemented `DRIVE_OUT_RAIDERS` victory evaluator (`>= 4/7` neutralized = Bitter Victory / Heavy Retribution; `< 4/7` = Pyrrhic Victory), live visible orbital-bound *Scythe* salvos on the Holotank, 6 expressive raid voice clips (`vespera_control_hail.mp3`, `vespera_factory_mayday.mp3`, `m07_ballistic_unmask.mp3`, `m07_factory_1..3_lost.mp3`), full-motion Admiral Vance videos (`briefing_m07.ogv`, `victory_m07.ogv`), and `CampaignState.record_mission_07_result()` (`-2 RANS Industry`, `-1/-2 RANS Will`, unlocking **Mission 08**).
- Completed & committed **Mission 08: *The Defense of New Geneva*** (`f78cfe2`, `MissionScenario.create_mission_08()`, `tests/test_mission_08.gd`):
  - Anchored on **New Geneva** (`new_geneva`, `10.1 lm` hyper-limit) pitting **10 Republic warships** — Glaive-armed **TF 14.2** (*Warspite*, *Valiant*, *Spitfire*, *Gallant*, *Halcyon*) + Starlance-only autonomous sister **TF 14.4** (*RANS Sovereign*, *Defiant*, *Tempest*, *Sentinel*, *Corsair*) — against a **9-ship two-pronged Vaelor invasion fleet** (`T+00:40` Northern Feint Vanguard + `T+02:20` Southern Assault Group with 2 *Dominion*-class LHAs *VHN Dominion* & *VHN Hegemon* driving on New Geneva II).
  - Implemented **Hybrid Joint Task Force Controls** (`ALLIED_TASK_FORCE` AI, `F2` / click *Sovereign* / Flag Comms directives `HOLD_SECTOR`, `INTERCEPT_HOSTILES`, `PINCER_FLANK`, `SUPPORT_FLAGSHIP`, TF 14.4 Holotank waypoint plotting, and Joint ToT Barrages), `DEFEND_SYSTEM_INVASION` victory evaluator (`1.2 lm` breach radius; Decisive Victory with *Sovereign* intact & `<= 2/5` TF 14.4 losses vs. Costly Victory), 7 expressive voice clips (`m08_sovereign_checkin.mp3`, `m08_sovereign_ack.mp3`, `m08_northern_feint.mp3`, `m08_dominion_invasion.mp3`, `m08_lha_down_1..2.mp3`, `m08_sovereign_lost.mp3`), full-motion Admiral Vance videos (`briefing_m08.ogv`, `victory_m08.ogv`), and `CampaignState.record_mission_08_result()`.
- Added **Sector Atlas Historical Missions Modal** (`CampaignState.get_missions_for_system()`, `scripts/sector_map_view.gd`, `tests/test_sector_atlas_history.gd`):
  - Multi-mission star systems (Caledon, New Geneva, Vespera, Cinder) now display a compact `HISTORICAL MISSIONS (N) →` button opening a modal archive of all earlier unlocked missions and story events for on-demand replay without crowding the system dossier.
- Implemented **Mission 09: *Operation Phoenix*** (Act III Opening — `MissionScenario.create_mission_09()`, `PLANETARY_ASSAULT_DROP`, `tests/test_mission_09.gd`):
  - Added **War Economy** & formal declaration of war in `CampaignState` (`war_economy_active`, `cinder_liberated`, `record_mission_09_result()`, unlocking Mission 09 after *Commissioning of RANS Dauntless*) and introduced **Major General Elena Morales** (1st Republic Marine Expeditionary Force, Variant B combat battle armor portrait + lip-sync frames `assets/portraits/elena_morales*.jpg`).
  - Generated and wired 3 new Hero Quality Meshy 7.5 2K PBR Alcyone Marine 3D models (`rans_lha_centurion.glb` at `42.0`u with 4 fitted heavy Republic PDS turrets, `rans_marine_dropship.glb` at `2.6`u, `rans_lac_kestrel.glb` at `4.6`u with dorsal Republic PDS turret) into `ShipMeshBuilder` (including `_flatten_baked_turret_pads()` and black side `MARINES` stencil decals), `ShipData`, `NavalIntelDB`, `cinematic_action_window.gd`, and `cinematic_showcase.tscn` (hotkeys **`P`** for Alcyone Marines and **`D`** for **RANS Dauntless**, with Dauntless's 5 dorsal PDS turrets snapped onto flattened hardpoints and bow serial shifted forward to `x = 6.2`).
  - Built reusable **Mid-Battle Video Event Overlay** in `bridge_ui.gd` (`MID_BATTLE_VIDEO_EVENT` auto-pausing simulation for **Station Breach** & **Atmospheric Drop** feeds with graceful portrait fallback), produced clean `Lavc63` full-motion **`briefing_m09.ogv`** (Admiral Vance + Major General Elena Morales, `DECODE_ERRORS=0`, synced subtitles & `RANS DAUNTLESS` header), and wired `CaledonVictoryModal.start_phoenix_debrief_call()`.
- Validation: all unit tests in `tests/test_bridge_command_state.gd`, `tests/test_veridian_event.gd`, `tests/test_concordia_event.gd`, `tests/test_cinder_event.gd`, `tests/test_naval_intel.gd`, `tests/test_sector_atlas_history.gd`, `tests/test_mission_04.gd`, `tests/test_mission_05.gd`, `tests/test_mission_06.gd`, `tests/test_mission_07.gd`, `tests/test_mission_08.gd`, `tests/test_mission_09.gd`, `tests/test_combat_bridge_integration.gd`, `tests/test_3d_engine_sync.gd`, `tests/test_bridge_ui_smoke.gd`, and `tests/test_mission_scenarios.gd` pass (`EXIT=0`).

## Current assessment

- **Mission 01 (*Diplomatic Immunity*)**, **Mission 02A (*Operation Starfall*)**, **Mission 02B (*Ghost Trail*)**, **Mission 03 (*Operation Glaive*)**, **Mission 04 (*Operation Lifeline*)**, **Mission 05 (*Sovereign Witness*)**, **Mission 06 (*Twilight Envoy*)**, **Mission 07 (*Broken Forge*)**, **Mission 08 (*The Defense of New Geneva*)**, all three Act II Story Events (*The Fall of the Armistice Line*, *The Concordia Hearing*, *The Coup of Ashfall*), **Hybrid Joint Task Force Command**, and the **RNI Naval Intelligence Compendium** are all implemented and verified, including full 3D PBR + hybrid assets, Sector Map Campaign Hub, fail-forward campaign consequences, expressive radio hails, and full-motion lip-synced subspace briefings & debriefings.
- **Next Milestone:** Produce the remaining Mission 09 media assets (`m09_station_breach.ogv`, `m09_atmospheric_drop.ogv`, `victory_m09.ogv`, and General Morales in-mission voice lines), playtest/balance Mission 09 (*Operation Phoenix*), and continue Act III.

## Mission 01: "Diplomatic Immunity"

- **Location:** Caledon System, Allied Independent Republic.
- **Objective:** Escort the diplomatic envoy aboard *RANS Warspite* to orbit above Caledon Prime and defeat a surprise ambush.
- **Starting state:** Cruise Condition; the mission teaches Battle Stations, sidewall orientation, and emergency maneuvering.
- **Friendly force:** Task Group 14.2 - the light cruiser *RANS Warspite* (Vanguard class), escorted by destroyers *RANS Spitfire* (counter-missile screen) and *RANS Gallant* (active sensor support).
- **Enemy force:** An unidentified raiding squadron of two light cruisers (CL) and four destroyers, using long-range salvos and flanking wings.
- **Approach:** At elevated time compression, EW detects anomalous gravity-wedge activity near an outer gas giant, first appearing as uncertain Ghost tracks.
- **Ambush:** Two enemy destroyers reveal themselves ahead while the enemy cruisers launch from the flank. The player raises the alert, plots an evasive burn, and assigns the destroyers to screen the flagship.
- **Counterplay:** Use the faster friendly destroyers to engage one enemy destroyer wing before the cruiser missile salvo arrives, splitting the ambush into more manageable local fights.

### Scope note

This is a strong campaign-opening mission, but the full 3-friendly-versus-6-enemy engagement is larger than the first simulation prototype needs to prove. Prototype its essential decisions first: a delayed/uncertain contact, an alert transition, a defensive order, and one timed missile-interception opportunity. The production mission can then scale up to the full force and staged phases after those mechanics work.

## Provisional ambush timeline

The following is a first-pass timing scaffold, not a balance commitment or final physics model. Times are simulation time; time compression changes wall-clock duration, not event ordering.

| Simulation time | Event | Provisional assumptions |
| :--- | :--- | :--- |
| T+0 | Mission begins in Cruise Condition. Passive sensors report anomalous, flickering Ghost tracks. | The reported observation is about 6 minutes old. The enemy cruisers are estimated about 8 light-minutes away; track uncertainty is visibly high. |
| T+0 to T+6 min | Player can investigate, change alert state, and choose whether to use the active sensor pod. | Use this quiet interval to learn the bridge and sensor display. Do not require a specific sensor choice to survive. |
| T+6 min | Two enemy destroyers reveal ahead at about 2 light-minutes. The enemy cruisers launch a first salvo from about 8 light-minutes. | Reveal and launch are separate events in the simulation, even if they happen close together. |
| T+8 min | The destroyer reveal is observed by the task force. | Approximately 2 minutes of one-way light delay from the forward wing. Player orders can now respond to the reveal. |
| T+14 min | The cruiser launch is observed; the incoming salvo is confirmed. | Approximately 8 minutes of one-way light delay from the cruisers. This is the intended auto-pause/tutorial cue. |
| T+26 min | The first salvo reaches the task force unless intercepted or otherwise defeated. | A provisional 20-minute missile flight from 8 light-minutes implies an average closing speed of 0.4c. This is only a timing placeholder pending the missile model. |
| By T+24 min | Friendly destroyers should have a chance to disrupt or defeat one enemy destroyer wing. | From the observed reveal at T+8, this allows 16 minutes for orders, maneuver, and engagement, while the first salvo remains a separate defensive problem. |

### Timing check

- Salvo warning arrives at T+14 and impact is at T+26: **12 minutes of response time** after the launch is observed.
- Destroyer reveal is observed at T+8 and the target window is T+24: **16 minutes to act** before the intended wing outcome.
- At 10x compression, those windows are about 72 and 96 seconds of real time respectively. A confirmed-salvo auto-pause is advisable for the tutorial.

### Movement and engagement consistency

The proposed 2-light-minute destroyer separation creates a 2-minute sensor delay, but it does not by itself make a physical ship-to-ship intercept achievable in the 16-minute window. From zero relative velocity, covering 2 light-minutes in 16 minutes requires an average closing speed of 0.125c; constant acceleration from rest would require roughly 8,000g. The ships could already have substantial relative velocity, but the GDD does not define it yet.

For the first prototype, keep the 2-light-minute reveal distance and interpret the friendly destroyers' initial response as a **missile engagement against the predicted destroyer-wing track**, rather than assuming they physically reach it. At a provisional 0.4c missile closing speed, that shot takes about 5 minutes over 2 light-minutes. Allowing 1 minute for the weapons officer to resolve and transmit the order puts the shot's arrival around T+14, well before the first enemy salvo's T+26 impact. This demonstrates sensor-lag prediction and timely engagement without requiring unsupported ship acceleration values.

This is a timing check, not a claim that one shot automatically destroys the wing. Target motion, solution uncertainty, EW, and hit probability still need rules. If direct maneuver interception is essential to the mission beat, first define initial velocities and acceleration limits, then re-check the geometry.

The timeline remains provisional and depends on sensor detection rules, order execution time, and the final missile trajectory model. The integration harness should test these dependencies rather than treating 0.4c as a settled missile speed.

## Completed milestone: time-stepped simulation harness

The math helpers are now exercised together without rendering:

- The simulation manager advances entity state in fixed 0.5-second simulation steps; presentation time compression feeds an accumulator rather than changing the math.
- Each entity has a bounded snapshot ring buffer with interpolated historical position, velocity, and acceleration.
- The Mission 01 integration test seeds eight minutes of pre-mission history and checks the 6-minute-old anomaly report, 2-minute destroyer reveal delay, 8-minute cruiser launch delay, friendly attack arrival, and incoming salvo time-to-impact.
- Ship movement, missile attack timing, and hit outcomes remain distinct; the missile counterattack is not a physical ship intercept or guaranteed kill.

**Result:** Deterministic headless scenario tests pass at 1x and 10x presentation compression.

## Completed milestone: 2D debug view

- Added `scenes/math_sandbox.tscn` as the project's runnable scene and `scripts/math_sandbox.gd` as its debug renderer.
- Display the friendly group, historical contacts, extrapolated positions and uncertainty, range rings, missile lead paths, mission time, and next event.
- Space pauses; `1`, `4`, and `0` select 1x, 4x, and 10x simulation speed.
- World state remains in double-precision arrays; conversion to canvas coordinates happens only while drawing.
- Missile tracks visualize constant-speed lead solutions; missile guidance, hits, and damage are not yet simulated.

**Result:** Godot 4.8 loads the debug scene headlessly without errors; both math and Mission 01 timing test suites pass.

## Completed milestone: bridge UI and first command loop

- The bridge layout was reviewed and accepted as easy to use; the math sandbox remains the default project scene.
- The mockup now uses Mission 01 simulation state for its clock, delayed contact reports, holotank, alert state, pause, and time compression.
- The Ghost is available at T+0, the destroyer report at T+8 minutes, and the cruiser launch report at T+14 minutes.
- The escort-screen order requires Battle Stations, resolves after 60 simulated seconds, and then moves both escorts toward formation slots using bounded acceleration. The acceleration cap (5,000 m/s²), speed cap (0.01c), response time, and slot positions are provisional tuning assumptions.
- Escort positions are drawn on the holotank; the status changes from maneuvering to formation established when both ships are within the position and relative-speed tolerances.
- The escort-screen order currently changes formation only; it has no direct defensive or combat effect.
- Active sensor requests and bridge-station actions remain placeholders.

**Result:** The first bridge order now produces deterministic, visible movement at 1x and 10x. The command-state tests cover delivery delay, movement, and formation arrival.

## Completed milestone: probabilistic single-missile interception

- One enemy missile launches at T+6 from a provisional 8-light-minute range at 0.4c; absent an interception, it reaches the task group at T+26.
- Its launch report appears at T+14. The player must raise Battle Stations and issue a counter-missile order; after a 60-second transmission delay, *Spitfire* fires one counter-missile at a provisional 0.4c.
- Both missile paths use constant-velocity simulation and the existing intercept solver. A reachable solution is not a guaranteed kill: hit chance is the provisional 0.8 weapon baseline multiplied by `8 / (8 + 2 + 1 + 1)` for sensor, jammer, decoy, and background-noise strengths (about 53%).
- A mission-seeded random roll resolves the shot at its intercept time, making each mission replay and its 1x/10x time-compression tests reproducible. A miss leaves the incoming missile on course to impact at T+26.
- Missile tracks, provisional hit chance, intercept/miss result, and the explicit "damage not modeled" status are shown in the bridge UI. Guided flight, changing EW conditions, damage, and multiple missiles are not yet modeled.

**Result:** Tests cover report gating, Battle Stations, duplicate orders, transmission/intercept timing, EW-adjusted probability, both seeded outcomes, unopposed impact, and time-compression invariance.

## Completed milestone: interactive EW and active sensors

- Replaced the fixed EW constants in `scripts/mission_01_bridge_state.gd` with mutable scenario state (`sensor_strength`, `enemy_jammer_strength`, `enemy_decoy_strength`, `background_noise`) and explicit emission/counter-EW flags.
- Added a toggleable **Active / Passive Sensor Mode** order (available even in Cruise Condition, with a 60-second order resolution delay). Active mode boosts friendly sensor strength (`8 -> 16`, tightening contact uncertainty by 50% without altering historical Ghost positions and raising pre-fire counter-missile hit chance from ~53% to 64%), while flagging task-group emissions as exposed.
- After a 2-minute light-speed delay from first active emission, enemy counter-EW activates (`+4` jamming), degrading track quality and making returning to passive sensors while exposed worse (~40%) than remaining stealthy (~53%).
- Replaced the placeholder active-scan button in `scripts/bridge_ui_mockup.gd` with live sensor-mode controls, emission/counter-EW status indicators, and a pre-fire `S / J / D / N -> Q / CM%` EW breakdown.

**Result:** All three headless test suites pass in Godot 4.8, covering active/passive order delay, unchanged historical Ghost positions, tightened uncertainty, light-delayed enemy counter-EW, monotonic degradation under higher jamming/decoy strength, pre-fire UI probability display, and 1x/10x time-compression invariance.

## Completed milestone: layered defense, damage model, and auto-pause

- Replaced the `"DAMAGE NOT MODELED"` placeholder in `scripts/mission_01_bridge_state.gd` with layered impact resolution at T+26:00:
  - **Point Defense (PD):** 25% base intercept chance from *Warspite*, boosted to **60%** (`+35%`) when *Spitfire* and *Gallant* have established the escort screen formation.
  - **Directional Sidewalls & Throats:** *Warspite* begins bow-on (`FORE` unshielded throat exposed) and can execute a Battle Stations **Present Port / Starboard Sidewall** roll order (60-second transmission delay). Intact sidewalls (`100` HP each) absorb the provisional `65` warhead damage cleanly; unshielded `FORE`/`AFT` throat hits apply damage directly to Hull HP (`100` max), with `0` hull triggering Mission Defeat.
- Added a toggleable **Auto-Pause on Salvo Warning** (`T+14:00`), enabled by default so players running at 10x compression automatically pause when the cruiser launch report arrives.
- Updated `scripts/bridge_ui_mockup.gd` with an `AUTO: ON/OFF` header toggle, live Hull/Sidewall/Aspect/PD telemetry, a Port/Starboard sidewall presentation button, a holotank aspect/shield arc indicator on *TG 14.2*, and clear Mission 01 salvo outcome reporting.

**Result:** All three headless test suites pass in Godot 4.8, covering T+14:00 auto-pause, Battle Stations gating and 60s delay for sidewall rolls, sidewall absorption vs. unshielded throat damage, lethal hull defeat, escort screen PD bonus, seeded PD intercept vs. impact outcomes, and 1x/10x time-compression invariance.

## Completed milestone: guided flight and destroyer wing counterplay

- Wired `TacticalMath.proportional_navigation_acceleration` (`N = 3`, bounded lateral acceleration) into `_before_simulation_step()` in `scripts/mission_01_bridge_state.gd` for both in-flight counter-missiles and offensive missiles.
- Added the Mission 01 offensive counterplay beat: once the forward destroyer wing report arrives at `T+08:00` and Battle Stations is raised, the player can order *RANS Gallant* to launch a `0.4c` guided strike (`fire_offensive_salvo()`, 60-second order delay) aimed via delayed-track extrapolation.
- The strike arrives well before the `T+24:00` window closes (~5-minute flight over 2 light-minutes). Defeating the forward destroyer wing reduces enemy jamming (`-1.0`), directly improving counter-missile hit probability against the incoming `T+26:00` cruiser salvo.
- Updated `scripts/bridge_ui_mockup.gd` with an **ENGAGE DESTROYER WING** control, live pre-fire hit probability and ETA readout, an `OFFENSIVE` holotank track, and defeated-contact rendering.

**Result:** All three headless test suites pass in Godot 4.8, covering T+08:00 / Battle Stations gating, 60s transmission delay, bounded PN guidance, pre-T+24:00 arrival, seeded hit/miss outcomes, jamming reduction on destroyer defeat, and 1x/10x time-compression invariance.

## Completed milestone: data-driven resources, multi-missile salvos, and station-driven bridge UI

- Extracted ship, missile, and mission configuration into modular Godot `Resource` scripts in `scripts/resources/`:
  - `ship_data.gd` (`ShipData`), `missile_data.gd` (`MissileData`), and `mission_data.gd` (`MissionData` with `create_mission_01_default()`).
- Refactored `scripts/mission_01_bridge_state.gd` to initialize from `MissionData` and simulate multi-missile salvo arrays (`_enemy_missiles`, `_counter_missiles`, `_offensive_missiles`) with per-missile PN guidance, intercept/PD/impact accounting, and aggregated `get_salvo_summary()` telemetry.
- Tuned escort-screen offsets (`0.015 lm × ±0.02 lm`) and acceleration so reactive escort screen orders issued at `T+14:00` establish formation before `T+26:00`.
- Upgraded `scripts/bridge_ui_mockup.gd` to a station-driven command console (`ASTROGATOR`, `TACTICAL`, `EW`, `FLAG COMMS`, `ENGINEERING`) with live station badges, smart non-overlapping holotank labels with leader lines, directional missile chevrons with flight paths, grouped salvo labels (`INBOUND MSL ×4`, `COUNTER MSL ×4`, `STRIKE MSL ×2`), and interactive hover tooltip cards (plus `1920×1080` at `1.25x` UI scale in `project.godot`).

**Result:** All three headless test suites pass in Godot 4.8, including a 120-missile salvo scale test (60 incoming + 60 counter-missiles) and reactive `T+14:00` escort screen validation; `scenes/bridge_ui_mockup.tscn` boots cleanly headlessly.

## Completed milestone: Mission 01 vertical slice (staged AI, magazines, briefing & debriefing)

- Added staged Mission 01 enemy AI state machine (`APPROACH → AMBUSH_WAVE_1 → WAVE_2_COMMITTED → FLANK_STRIKE → RETREATING`) in `scripts/mission_01_bridge_state.gd` driven by `MissionData`:
  - **Wave 1** (4 cruiser missiles, launched `T+06:00`, reported `T+14:00` with auto-pause, impact `T+26:00`).
  - **Conditional Flanking Salvo** (2 forward destroyer missiles, launched `T+20:00`, reported `T+22:00` with auto-pause, impact `T+25:00`) — **prevented** if the player defeats the forward destroyer wing beforehand.
  - **Wave 2** (4 cruiser missiles, launched `T+16:00`, reported `T+24:00` with auto-pause, impact `T+36:00`), with light-speed report gating so counter-missiles never target unreported waves.
- Added finite salvo magazines (`2` Counter-Missile salvos on *Spitfire*, `2` Strike salvos on *Gallant*) with a `02:00` tube reload timer and live `MAG X/Y` / reload readouts in the Tactical station.
- Added a **Tactical Briefing** overlay on launch (pauses until `BEGIN MISSION`) and an **After-Action Debriefing** overlay on victory/defeat with full hull/sidewall, destroyer-wing, salvo, and magazine breakdowns, plus **Inspect Holotank** and **Replay Mission** controls.
- Promoted `scenes/bridge_ui_mockup.tscn` to `run/main_scene` (`Aegis of the Starlight`) in `project.godot`.

**Result:** All three headless test suites pass in Godot 4.8, covering staged wave auto-pauses, flanking salvo launch vs. prevention, magazine expenditure and reload cooldowns, Wave 2 counter-salvo engagement, and debriefing totals; `scenes/bridge_ui_mockup.tscn` boots cleanly headlessly.

## Completed milestone: 3D PBR optical feed, Admiral UX, CIC immersion & two-way counter-fire

- Replaced procedural ships/missiles with calibrated Meshy 2K PBR `.glb` assets (`warspite.glb`, `republic_destroyer.glb`, `raider_cruiser.glb`, `raider_destroyer.glb`, `marine_shuttle.glb`, `pd_turret_republic.glb`, `pd_turret_raider.glb`, `missile_republic_strike.glb`, `missile_republic_cm.glb`, `missile_raider.glb`, `missile_raider_cm.glb`) plus a 3-layer procedural shader planet (**Caledon Prime**) and Voronoi GLB mesh-shattered wreckage.
- Upgraded `scripts/cinematic_action_window.gd` with 4 non-repeating camera variants per scene, procedural nebula skybox + ACES bloom, velocity speed-streaks, launch flashes, 3D trauma camera shake, staggered outer-hull bay launches, exact hull-surface impacts, RAM template caching + deferred ship builds, and the standalone `F6` showcase (`scenes/cinematic_showcase.tscn`).
- Added Admiral-level Astrogator 3-plot intercepts with a 2.8× Tactical Zoom Inset showing light-delayed probable enemy courses, target-driven rule-based Tactical action cards + click-to-Tactical lock brackets, two-way counter-missile defense (Vaelor *Talon Cluster* interceptors), close-range hostile energy weapons, Marine Boarding & Vaelor Hegemony intel capture, and Bridge CIC immersion (`bridge_audio.gd` with single-blast submarine klaxon, steady low-light Battle Stations theme, *Warspite* status mini-diagram, 1-line Officer Callout Strip, and pulsing station badges).

**Result:** `scenes/bridge_ui_mockup.tscn`, `scenes/cinematic_showcase.tscn`, and `tests/test_bridge_command_state.gd` all pass cleanly in Godot 4.8 headless.

## Immediate next step: Phase 4 (Campaign, Factions & Engineering)

- Implement `FactionData.gd` `Resource` with the 6 core strategic stats + story-tree modifiers (`Base Value + Story Modifiers`) from GDD §4.2–4.4 and seed the 6 sector factions.
- Wire up **Engineering** station actions (damage control / sidewall recharge or reactor overdrive) so all 5 bridge stations have active decisions.
- Build the Sector Hyper-Junction Star Map & between-mission campaign loop leading into **Mission 02 (*Operation Starfall*)**.

## Core simulation math: sandbox v0 proposal

These are deliberately simple starting rules for a 2D prototype. They are not final balance values. Use simulation seconds and meters internally, with double-precision state as intended by the GDD. Keep time compression outside the equations: it changes how quickly simulation steps are requested, not the simulated result.

### Newtonian movement

For constant acceleration during a simulation step `dt`:

```text
p_next = p + v * dt + 0.5 * a * dt^2
v_next = v + a * dt
```

Clamp commanded acceleration to the ship's `a_max`. This gives an explicit flip-and-burn maneuver: rotate the thrust vector against the velocity vector to reduce speed; the ship does not stop or turn instantaneously.

### Light-delay tracks

For sensor-to-target distance `d` and light speed `c = 299,792,458 m/s`:

```text
delay = d / c
observed_state = target_snapshot(current_sim_time - delay)
predicted_position = observed_position + observed_velocity * delay
                     + 0.5 * estimated_acceleration * delay^2
uncertainty_radius = base_uncertainty + velocity_error * delay
                     + 0.5 * acceleration_error * delay^2
```

The holotank can render the historical observation as the Ghost and the extrapolated estimate with its uncertainty radius. EW can reduce track quality and widen uncertainty; it should not silently rewrite the historical observation.

### Missile intercept

For a first-pass lead solution, treat the missile as having constant effective speed `s` relative to its launch platform and the target as having constant velocity during the prediction. Let `r = target_position - missile_position` and `u = target_velocity - inherited_missile_velocity`. Solve for the smallest positive `t`:

```text
(dot(u, u) - s^2) * t^2 + 2 * dot(r, u) * t + dot(r, r) = 0
aim_point = target_position + target_velocity * t
```

No positive real solution means there is no intercept at that speed under the current constant-velocity assumptions; handle the near-linear case when the quadratic coefficient is approximately zero. The lead point initializes the shot. Later target updates are handled by guidance, not by teleporting the missile's aimpoint. For the timing example only, `s = 0.4c` gives a nominal 20-minute flight over 8 light-minutes and 5 minutes over 2 light-minutes. It remains a placeholder, not a chosen weapon statistic.

Use the lead point to initialize the shot, then use a bounded proportional-navigation command in flight. With `r = target_position - missile_position`, `v_rel = target_velocity - missile_velocity`, closing speed `V_c = max(0, -dot(r, v_rel) / |r|)`, and line-of-sight rate `los_rate = cross_2d(r, v_rel) / |r|^2`:

```text
a_lateral = min(N * V_c * abs(los_rate), max_lateral_acceleration)
a_command = sign(los_rate) * perpendicular(normalize(missile_velocity)) * a_lateral
```

Start with navigation constant `N = 3` as a tunable prototype value. Handle near-zero range/speed explicitly, and integrate with the same bounded-acceleration movement model. This guidance law changes the trajectory; it does not guarantee a hit.

### Electronic warfare

Use a normalized track-quality score as the first abstraction:

```text
track_quality = sensor_strength
                / (sensor_strength + jammer_strength
                   + decoy_strength + background_noise)
hit_probability = weapon_baseline_probability * track_quality
```

Clamp probabilities to `[0, 1]`; define non-negative strengths and a non-zero background-noise floor. Increasing jamming or decoy strength must not improve the attacker's track quality. Keep active-sensor emission/reveal as a separate consequence, so better detection has a tactical cost.

### Sandbox checks

- At 8 light-minutes, one-way sensor delay is 8 minutes; at 2 light-minutes, it is 2 minutes.
- The lead solver returns the 20-minute / 5-minute nominal missile ETAs for the static-target timing cases above.
- Proportional navigation turns toward a crossing target with bounded lateral acceleration; a non-maneuvering target on the lead point does not cause unbounded steering.
- A non-interceptable target trajectory returns no positive intercept time; a reachable crossing trajectory returns a positive time and lead point.
- Larger jamming or decoy strength lowers track quality and cannot increase hit probability.
- Increasing time compression leaves simulated positions, event order, and intercept results unchanged for the same simulation-time inputs.
- Before coding at meter-scale, verify that the Godot build uses double-precision simulation state; otherwise use a deliberate local-origin scheme instead of relying on default vector precision.

## Proposed roadmap

### 0. De-risk the design *(Completed)*

- Prototype simplified formulas and units for light delay, missile interception, and EW.
- Sketch and review the bridge screen and map the primary command interactions.
- Agree on the initial playable scope and a measurable performance target.

**Exit:** Met. First-pass rules, reviewed bridge-screen prototype, Mission 01 vertical-slice scope, and 3v6 / 60 FPS target are all confirmed.

### 1. Build the simulation prototype *(Completed)*

- Implement Newtonian movement and simulation-time controls.
- Add historical sensor tracks and delayed contact rendering.
- Prototype missile interception and validate it with debug visualization and focused tests, using a bounded encounter inspired by Mission 01.
- Check that the planned destroyer response can engage a flanking wing before the cruiser salvo arrives.

**Exit:** Met. Deterministic 2D simulation demonstrates Newtonian movement, light-delay tracks, guided multi-missile salvos, defensive orders, and destroyer-wing counterplay at 1x and 10x compression.

### 2. Prove the command experience *(Completed)*

- Implement the holotank’s essential interactions, time controls, and basic bridge orders.
- Represent order execution and communication delays.
- Keep the 3D bridge and optical/PiP feed minimal until the core loop is clear.

**Exit:** Met. Station-driven bridge UI (`ASTROGATOR`, `TACTICAL`, `EW`, `FLAG COMMS`, `ENGINEERING`) with live status badges, non-overlapping holotank labels, directional missile paths, hover tooltips, `T+14:00` auto-pause, and 60-second order execution delays is playable and verified at `1920×1080` (`1.25x` UI scale).

### 3. Deliver a combat vertical slice *(Completed)*

- Add simplified EW, counter-missiles, point defense, sidewalls, and a basic enemy.
- Build one complete mission using the core command and combat loop.
- Check that the interface communicates contact uncertainty and incoming threats.

**Exit:** Met. Mission 01 ("Diplomatic Immunity") is playable from Tactical Briefing through multi-wave combat and After-Action Debriefing/Replay, with interactive EW, guided multi-missile salvos, finite magazines/reloads, escort PD screen, directional sidewalls, and hull integrity all represented and verified.

### 4. Expand fleet and campaign systems

- Implement `FactionData.gd` (6 strategic stats + story-tree modifiers) and the 6-faction Sector Hyper-Junction Star Map (`RANS`, `VHN`, `CSDF`, `USFN`, `TDF`, Ashari Syndicate).
- Wire active **Engineering** station orders (damage control / sidewall recharge / reactor overdrive).
- Add ship classes, divisions, fleet/loadout setup, officer progression, and **Mission 02 (*Operation Starfall*)** + between-mission campaign loop.

**Exit:** The campaign can progress across multiple missions with meaningful faction-stat, fleet, and crew choices.

### 5. Validate scale and prepare for release

- Test against the agreed engagement-size and performance targets, including large missile/LAC counts if they remain in scope.
- Improve usability, accessibility, stability, and presentation.
- Run end-to-end playtesting and fix issues that prevent mission completion or tactical comprehension.

**Exit:** The agreed release scope is stable and performs acceptably on the target PC configuration.

## Confirmed scope & design decisions

- **First playable release target:** One complete playable mission — the **Mission 01 ("Diplomatic Immunity") vertical slice** from start through victory/defeat.
- **Initial engagement scale & performance target:** Small squadron scale (**3v6 ships, ~50–150 active missiles**) running at **60 FPS on a mid-range PC**. Larger fleet/LAC engagements (50+ ships) remain a Phase 5 validation target.
- **Essential features for the first slice:** 2D Holotank bridge UI, interactive EW / active sensors, layered defense (counter-missiles, point defense, directional sidewalls, hull HP), and Mission 01 win/loss states.
- **Deferred to later phases:** 3D flagship bridge shell & dynamic alert lighting, 3D optical / PiP action camera, crew XP/stress, and between-mission campaign/loadout screens.
- **Mission 01 enemy cruisers:** **2 Light Cruisers (CL)**.
- **Step 1 (Interactive EW) model:** Toggleable **Active / Passive sensor mode** with a 60-second order resolution delay. Active mode boosts friendly `sensor_strength` (improving track quality and counter-missile hit probability) while raising an emission/exposed flag that lets enemy counter-EW and targeting improve after light-speed delay.
- **Step 2 (Layered Defense & Damage) model:** Surviving missiles resolve through **Point Defense** (boosted when *Spitfire* is established in screen formation) → **Directional Sidewalls** (Port/Starboard shields, unshielded Fore/Aft throats) → **Hull HP**, leading to Mission 01 outcome states.

## Remaining open details (to refine during implementation)

- Exact numerical tuning for active-sensor strength, enemy counter-EW response magnitude, PD interception probabilities, sidewall capacity, and hull HP.
- Whether direct ship-to-ship intercept velocities/accelerations will be added later or if the Mission 01 forward destroyer engagement remains missile-based.

## Planning notes

- Treat the 50+ ship and LAC-scale engagement as a performance target to validate, not an assumption that the initial architecture will already meet it.
- Establish acceptance criteria for each phase before adding content.
- Revisit sequencing and estimates after the math prototype and UI wireframe are reviewed.
