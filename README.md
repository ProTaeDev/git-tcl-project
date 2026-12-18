# 🌙 THE CRESCENT LEGEND — Combat Prototype (Phase 1 + v0.2 Weakness & Break)

A playable, data-driven **2D Turn-Based JRPG Combat Core & UX Prototype** built in **Godot 4.x (GDScript)** with zero external assets.

> **Status:** Phase 1 + Addendum v0.2 (Weapon, Element & Stagger / Break System) Complete — Ready for playtesting before Phase 2 (Ultimate Framework).

---

## 1. Project Structure

```text
git-tcl-project/
├── project.godot                  # Godot 4.x project config (GL Compatibility, 1280x720)
├── icon.svg                       # Procedural Crescent Moon project icon
├── README.md
├── scenes/
│   └── main.tscn                  # Entry scene loading BattleScene
├── src/
│   ├── data/                      # Editable Resource definitions (data-driven)
│   │   ├── attack_definition.gd   # v0.2: 3-Layer Attack Classification (Category / Weapon / Element / Stagger)
│   │   ├── battle_config.gd       # CTB constants, AP rules, Weakness/Break multipliers, debug flags
│   │   ├── combatant_data.gd      # Character / Enemy stats (DEF & MDEF), skills, WeaknessProfile, Stagger
│   │   ├── item_data.gd           # Consumable item definitions
│   │   ├── scenario_data.gd       # Battle scenario definitions
│   │   ├── skill_data.gd          # Skill categories + AttackDefinition
│   │   ├── status_effect_data.gd  # Buff / Debuff / Shield status definitions (separate from Break)
│   │   └── weakness_profile.gd    # v0.2: Non-compounding Weapon / Element / Category affinities
│   ├── config/
│   │   └── default_database.gd    # Default 8-character roster, skills, items, enemies, and 3 scenarios
│   ├── core/                      # Pure Game Logic (decoupled from UI & animation)
│   │   ├── action_resolver.gd     # Action resolution integrating DamageCalculator, Stagger & Break CTB Delay
│   │   ├── battle_logger.gd       # Structured turn counter & combat log
│   │   ├── battle_manager.gd      # Main battle state machine & signal emitter
│   │   ├── combat_event_bus.gd    # v0.2: Decoupled signal hub for weakness, stagger, break & CTB delay events
│   │   ├── combatant_state.gd     # Runtime HP/AP/DEF/MDEF/KO/Status/CTB/Stagger/Ultimate state
│   │   ├── damage_calculator.gd   # v0.2: Physical (DEF) vs Magical (MDEF), Weakness/Resist & Break math
│   │   ├── enemy_ai.gd            # Basic enemy & boss AI
│   │   ├── item_manager.gd        # Party inventory management
│   │   ├── party_manager.gd       # 8-hero roster (Active 4 + Reserve 4) & mid-battle Swap
│   │   ├── skill_manager.gd       # Skill queries & AP validation
│   │   ├── stagger_component.gd   # v0.2: Stagger Points & Break State (separated from Status Effects)
│   │   ├── team_resonance_manager.gd # Phase 2 hook: Full Moon Resonance gauge
│   │   ├── turn_scheduler.gd      # Deterministic FFX-style CTB scheduler, live preview & Break Delay
│   │   └── ultimate_manager.gd    # Phase 2 hook: Individual Ultimate gauge
│   └── ui/                        # 2D Side-View UX & Sandbox Tools (pure Control/StyleBox)
│       ├── battle_scene.gd        # Wires BattleManager signals to HUD & 2D Battlefield
│       ├── battlefield_view.gd    # 2D side-view stage, clickable targets, floating numbers, lunge/shake
│       ├── command_menu_panel.gd  # Attack / Skill / Item / Defend / Swap / Ultimate (Ph.2)
│       ├── debug_config_modal.gd  # Live multipliers (HP/AP/SPD/DMG), AP regen, Turn Counter toggle
│       ├── info_log_panel.gd      # Target stat inspector & color-coded Battle Log
│       ├── party_setup_modal.gd   # Pick Active 4 / Reserve 4 from all 8 heroes + Sandbox enemy lineup
│       ├── party_status_panel.gd  # Active party HP / AP / Status / Phase 2 Ult % HUD
│       ├── result_overlay.gd      # Victory / Defeat overlay with Restart & Party Setup
│       ├── turn_order_panel.gd    # Top-right NEXT TURNS (CTB) panel (8 upcoming turns)
│       └── ui_theme.gd            # Programmatic StyleBoxFlat palette
└── tests/
    └── test_combat_core.gd        # Automated headless test suite (28 assertions)
```

---

## 2. How to Run & Playtest

### Option A — Godot Editor (Interactive Playtesting)
1. Open **Godot 4.x** (verified on Godot 4.7.1; compatible with 4.2+).
2. Import `project.godot` from this folder.
3. Press **F5** (Run Project) — `scenes/main.tscn` launches directly into the Combat Sandbox.

### Option B — Automated Headless Test Suite
Run from PowerShell / Terminal:
```powershell
Godot_v4.7.1-stable_win64.exe --headless --path . -s res://tests/test_combat_core.gd
```

---

## 3. How to Test Features

- **CTB Turn Order (Top-Right):** Watch `NEXT TURNS (CTB)`. Hovering over **Attack / Skill / Item / Defend / Swap** previews how that action's recovery weight shifts your next turn on the timeline (FFX-style).
- **All 8 Characters:** Click **Party Setup** in the top debug bar to assign any 4 of the 8 characters (**Alex, Lena, Max, Celia, Luna, Elf 06, Demon 07, Wolf 08**) to Active and 4 to Reserve.
- **Mid-Battle Swap:** On any hero's turn, click **Swap** to exchange them with a living Reserve member; the 2D Battlefield and CTB Turn Order update immediately.
- **Targeting:** When selecting a single-target Attack, Skill, or Item, click either the target button in the Command Menu **or** click directly on the unit on the 2D Battlefield.
- **Scenarios:** Switch between **Basic Battle**, **Giant Frog (Boss)**, and **Combat Sandbox** (custom enemy lineup configurable via **Party Setup**).
- **Debug Config & Speed:** Use **Speed (1x / 2x / 4x)** for fast iteration, **Restart** for clean resets, and **Debug Config** to tune HP/AP/SPD/DMG multipliers, AP regen, or enable the experimental **Turn Counter**.

- **Weakness, Stagger & Break (v0.2):**
  - Every enemy shows a segmented Stagger bar (`Stg: ●●● (3/3)`) and `W:` weakness summary on the Battlefield.
  - Attack & Skill buttons show their 3-layer classification (`Phys/Pierce`, `Phys/Pierce/Fire`, `Mag/Fire`, etc.).
  - Hitting a weakness displays `WEAK!` and reduces Stagger Points; reducing Stagger to `0` triggers `★ BREAK!`, amplifies damage (`1.5x`), marks `[BRK]` in `NEXT TURNS`, and pushes the enemy down the CTB queue.
  - Click **Debug Log: OFF/ON** on the top bar (or open **Debug Config**) to inspect exact Category/Weapon/Element/Multiplier/Stagger/CTB Delay telemetry for every hit and tune all multipliers live.

---

## 4. Acceptance Criteria — Test Results (Phase 1 + v0.2)

Verified via `res://tests/test_combat_core.gd` (**45/45 passed**) and headless scene smoke test (**0 errors**):

### Phase 1
- [x] Opens in Godot 4.x with zero external assets
- [x] Select any 4 Active Party members from the 8-character Roster
- [x] Displays HP / AP accurately across HUD and Battlefield
- [x] Attack / Skill / Item / Defend all execute full Action Flows
- [x] Mid-battle Swap exchanges Active and Reserve members cleanly
- [x] Top-right CTB Turn Order matches actual turn execution order deterministically
- [x] Enemy Turn AI executes attacks and skills (including Giant Frog AoE/delay)
- [x] Victory / Defeat / Restart reset all state cleanly
- [x] Scenario switching (`Basic Battle`, `Giant Frog`, `Combat Sandbox`) works repeatedly
- [x] Phase 2 architecture hooks (`UltimateManager`, `TeamResonanceManager`, gauges) are in place

### Addendum v0.2 (Weapon, Element & Stagger / Break)
- [x] Physical (`DEF`) and Magical (`MDEF`) use separate defense stats
- [x] Weapon / Element Weakness & Resistance work without compounding multiple weaknesses
- [x] Stagger Points decrease only on Weakness hits (Normal attacks do not reduce Stagger)
- [x] Reaching 0 Stagger immediately triggers Break State
- [x] Broken enemies take amplified damage (`1.5x` default, tunable)
- [x] CTB Preview (`NEXT TURNS`) immediately reflects Break Delay and `[BRK]` badge
- [x] Broken enemies recover on their delayed turn and restore Stagger Points
- [x] Repeated Weakness hits while Broken do NOT stack CTB delay (no Infinite Break Loop)
- [x] All multipliers and Break parameters are tunable via `BattleConfig` / Debug Config
- [x] Restart resets HP, AP, Stagger, Break State, and CTB Queue cleanly
- [x] Battles remain winnable with normal attacks without requiring Break every time

---

## 5. Known Issues (Phase 1 Prototype)

1. **Placeholder Visuals:** Units use programmatic colored cards/silhouettes rather than animated sprites (intentional for Phase 1).
2. **Swap on KO'd Active Unit:** Currently, Swap is triggered by the active hero taking their turn (swapping themselves out). Swapping a *different* KO'd ally out during another hero's turn is not yet added—use **Crescent Leaf** to revive KO'd allies, or we can add "Swap Any Slot" if desired during playtesting.
3. **Mouse-First Controls:** Full keyboard/gamepad shortcut navigation is not yet bound (planned after UX layout is finalized).

---

## 6. Architecture Recommendations for Phase 2 & Beyond

1. **External `.tres` Data Files:** Currently `DefaultDatabase` constructs Resources in code for zero-setup portability. Once stats stabilize, saving each character/skill/scenario as `.tres` files under `resources/` will allow designers to tweak values directly in the Godot Inspector.
2. **Phase 2 — Individual Ultimates:** `CombatantData` already has `ultimate_name`, `ultimate_concept`, and `ultimate_skill`, and `UltimateManager` tracks `ultimate_gauge` independently of AP. Enabling the **Ultimate** button only requires populating `ultimate_skill` per hero and adding `execute_player_ultimate()` to `BattleManager`.
3. **Phase 2 — Full Moon Resonance:** `TeamResonanceManager` already accumulates resonance on ally actions. In Phase 2, add a `ResonanceRule` strategy resource so you can easily experiment with different conditions (4-active vs 8-roster, Luna requirement, party-composition synergy bonuses) without touching `BattleManager`.
4. **Phase 3 — Visual & Gimmick Swap-In:** Because `src/core/` has zero references to `Control` or `Node2D`, you can replace `BattlefieldView` with `Node2D` + `AnimatedSprite2D` + `AnimationPlayer` and add new combat gimmicks (e.g., Lunar Phases, Combo Chains, Break Gauges) as modular services subscribed to `BattleManager` signals.
