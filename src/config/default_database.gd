class_name DefaultDatabase
extends RefCounted
## Builds default editable Resource configurations for The Crescent Legend Combat Prototype.
## Includes v0.2 3-Layer Attack Classification (Damage Category, Weapon, Element),
## Weakness/Resistance Profiles, separate DEF/MDEF, and Stagger Points.


static func create_default_config() -> BattleConfig:
	return BattleConfig.new()


static func create_status(
	p_id: String,
	p_name: String,
	p_type: StatusEffectData.EffectType,
	p_mag: float,
	p_duration: int,
	p_badge: String,
	p_color: Color,
	p_debuff: bool = false
) -> StatusEffectData:
	var s := StatusEffectData.new()
	s.id = p_id
	s.display_name = p_name
	s.effect_type = p_type
	s.magnitude = p_mag
	s.duration_turns = p_duration
	s.badge_text = p_badge
	s.badge_color = p_color
	s.is_debuff = p_debuff
	return s


static func create_skill(
	p_id: String,
	p_name: String,
	p_desc: String,
	p_cat: SkillData.Category,
	p_target: SkillData.TargetType,
	p_ap: int,
	p_power: float,
	p_hits: int = 1,
	p_delay: float = 1.0,
	p_shift: float = 0.0,
	p_status: StatusEffectData = null,
	p_attack: AttackDefinition = null,
	p_ult: bool = false
) -> SkillData:
	var sk := SkillData.new()
	sk.id = p_id
	sk.display_name = p_name
	sk.description = p_desc
	sk.category = p_cat
	sk.target_type = p_target
	sk.ap_cost = p_ap
	sk.power = p_power
	sk.hit_count = p_hits
	sk.ctb_delay_weight = p_delay
	sk.target_ctb_shift = p_shift
	sk.status_effect = p_status
	sk.attack_definition = p_attack
	sk.is_ultimate = p_ult
	return sk


static func create_party_roster() -> Array[CombatantData]:
	var roster: Array[CombatantData] = []
	var DC := AttackDefinition.DamageCategory
	var WT := AttackDefinition.WeaponType
	var ET := AttackDefinition.ElementType

	# 1. Alex — Lancer (Physical + Pierce + Neutral)
	var alex := CombatantData.new()
	alex.id = "alex"
	alex.display_name = "Alex"
	alex.class_name_label = "Lancer"
	alex.role_summary = "Physical DPS (Pierce)"
	alex.level = 10
	alex.max_hp = 155
	alex.max_ap = 40
	alex.starting_ap = 20
	alex.atk = 30
	alex.def_stat = 16
	alex.mdef_stat = 12
	alex.mag = 12
	alex.spd = 23
	alex.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.NEUTRAL, 1)
	alex.accent_color = Color(0.24, 0.56, 0.98)
	alex.icon_symbol = "▲"
	alex.ultimate_name = "Crescent Thrust"
	alex.ultimate_concept = "Powerful Spear Attack"
	alex.skills = [
		create_skill(
			"alex_piercing_lance", "Piercing Lance",
			"High-impact spear thrust (1.75x ATK, Pierce).",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			12, 1.75, 1, 1.05, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.NEUTRAL, 2)
		),
		create_skill(
			"alex_crescent_sweep", "Crescent Sweep",
			"Wind-infused sweeping arc hitting all enemies (1.15x ATK, Slash/Wind).",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.ALL_ENEMIES,
			16, 1.15, 1, 1.15, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.WIND, 1)
		),
	]
	roster.append(alex)

	# 2. Lena — Archer (Physical + Pierce + Fire/Neutral)
	var lena := CombatantData.new()
	lena.id = "lena"
	lena.display_name = "Lena"
	lena.class_name_label = "Archer"
	lena.role_summary = "Ranged DPS (Pierce / Fire)"
	lena.level = 10
	lena.max_hp = 130
	lena.max_ap = 45
	lena.starting_ap = 22
	lena.atk = 28
	lena.def_stat = 13
	lena.mdef_stat = 15
	lena.mag = 16
	lena.spd = 28
	lena.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.NEUTRAL, 1)
	lena.accent_color = Color(0.92, 0.28, 0.34)
	lena.icon_symbol = "➤"
	lena.ultimate_name = "Starfall Volley"
	lena.ultimate_concept = "Precision / Multi-shot"
	var def_break := create_status("def_down", "DEF Down", StatusEffectData.EffectType.DEBUFF_DEF, 0.25, 3, "DEF-", Color(0.95, 0.45, 0.35), true)
	lena.skills = [
		create_skill(
			"lena_flame_volley", "Flame Arrow",
			"Fires 2 fire-tipped arrows (0.85x ATK x2, Pierce/Fire). Stagger 1 total.",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			11, 0.85, 2, 0.85, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.FIRE, 1, false)
		),
		create_skill(
			"lena_pinning_arrow", "Pinning Arrow",
			"Pierce shot (1.2x ATK) that lowers target DEF (-25%) and delays their turn.",
			SkillData.Category.DEBUFF, SkillData.TargetType.SINGLE_ENEMY,
			14, 1.2, 1, 1.0, 14.0, def_break,
			AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.NEUTRAL, 1)
		),
	]
	roster.append(lena)

	# 3. Max — Guardian (Physical + Strike + Earth)
	var max_char := CombatantData.new()
	max_char.id = "max"
	max_char.display_name = "Max"
	max_char.class_name_label = "Guardian"
	max_char.role_summary = "Tank (Strike / Earth)"
	max_char.level = 10
	max_char.max_hp = 210
	max_char.max_ap = 35
	max_char.starting_ap = 20
	max_char.atk = 22
	max_char.def_stat = 26
	max_char.mdef_stat = 18
	max_char.mag = 12
	max_char.spd = 17
	max_char.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.EARTH, 1)
	max_char.accent_color = Color(0.24, 0.78, 0.44)
	max_char.icon_symbol = "■"
	max_char.ultimate_name = "Aegis Bastion"
	max_char.ultimate_concept = "Guardian Protection"
	var aegis_shield := create_status("aegis_shield", "Guard Shield", StatusEffectData.EffectType.SHIELD, 45.0, 3, "SHD", Color(0.35, 0.90, 0.65), false)
	var atk_down := create_status("atk_down", "ATK Down", StatusEffectData.EffectType.DEBUFF_ATK, 0.25, 2, "ATK-", Color(0.95, 0.55, 0.30), true)
	max_char.skills = [
		create_skill(
			"max_bulwark", "Iron Bulwark",
			"Grants a protective 45 HP Shield to all active allies.",
			SkillData.Category.SHIELD, SkillData.TargetType.ALL_ALLIES,
			14, 0.0, 1, 0.95, 0.0, aegis_shield,
			AttackDefinition.create(DC.NONE, WT.NONE, ET.NEUTRAL, 0)
		),
		create_skill(
			"max_shield_bash", "Quake Bash",
			"Heavy Strike/Earth slam (1.35x ATK) weakening enemy ATK (-25%).",
			SkillData.Category.DEBUFF, SkillData.TargetType.SINGLE_ENEMY,
			10, 1.35, 1, 1.0, 0.0, atk_down,
			AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.EARTH, 2)
		),
	]
	roster.append(max_char)

	# 4. Celia — Cleric (Healer / Support, Strike basic)
	var celia := CombatantData.new()
	celia.id = "celia"
	celia.display_name = "Celia"
	celia.class_name_label = "Cleric"
	celia.role_summary = "Healer / Support (Strike)"
	celia.level = 10
	celia.max_hp = 135
	celia.max_ap = 55
	celia.starting_ap = 30
	celia.atk = 15
	celia.def_stat = 15
	celia.mdef_stat = 24
	celia.mag = 30
	celia.spd = 21
	celia.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.NEUTRAL, 1)
	celia.accent_color = Color(0.92, 0.94, 0.98)
	celia.icon_symbol = "✚"
	celia.ultimate_name = "Sanctuary Hymn"
	celia.ultimate_concept = "Major Healing / Blessing"
	var def_up := create_status("def_up", "Blessing DEF+", StatusEffectData.EffectType.BUFF_DEF, 0.25, 3, "DEF+", Color(0.75, 0.92, 1.0), false)
	celia.skills = [
		create_skill(
			"celia_mend", "Radiant Mend",
			"Restores a large amount of HP to one ally (2.4x MAG).",
			SkillData.Category.HEAL, SkillData.TargetType.SINGLE_ALLY,
			12, 2.4, 1, 0.90, 0.0, null,
			AttackDefinition.create(DC.NONE, WT.NONE, ET.NEUTRAL, 0)
		),
		create_skill(
			"celia_prayer", "Sanctuary Prayer",
			"Heals all active allies (1.45x MAG) and raises DEF (+25%).",
			SkillData.Category.HEAL, SkillData.TargetType.ALL_ALLIES,
			20, 1.45, 1, 1.05, 0.0, def_up,
			AttackDefinition.create(DC.NONE, WT.NONE, ET.NEUTRAL, 0)
		),
	]
	roster.append(celia)

	# 5. Luna — Moonlight Maiden (Magical Water / Turn Support)
	var luna := CombatantData.new()
	luna.id = "luna"
	luna.display_name = "Luna"
	luna.class_name_label = "Moonlight Maiden"
	luna.role_summary = "Buff / Turn Support (Water)"
	luna.level = 10
	luna.max_hp = 130
	luna.max_ap = 55
	luna.starting_ap = 28
	luna.atk = 16
	luna.def_stat = 14
	luna.mdef_stat = 24
	luna.mag = 28
	luna.spd = 26
	luna.basic_attack = AttackDefinition.create(DC.MAGICAL, WT.NONE, ET.WATER, 1)
	luna.accent_color = Color(0.45, 0.88, 0.98)
	luna.icon_symbol = "☾"
	luna.ultimate_name = "Lunar Convergence"
	luna.ultimate_concept = "Moonlight Support / Turn Control"
	var spd_up := create_status("spd_up", "Lunar Haste", StatusEffectData.EffectType.BUFF_SPD, 0.25, 3, "SPD+", Color(0.45, 0.95, 1.0), false)
	var atk_up := create_status("atk_up", "Moonlight Might", StatusEffectData.EffectType.BUFF_ATK, 0.25, 3, "ATK+", Color(0.55, 0.85, 1.0), false)
	luna.skills = [
		create_skill(
			"luna_accelerate", "Crescent Haste",
			"Advances an ally's next turn on the CTB timeline and grants SPD +25%.",
			SkillData.Category.TURN_MANIPULATION, SkillData.TargetType.SINGLE_ALLY,
			14, 0.0, 1, 0.85, -22.0, spd_up,
			AttackDefinition.create(DC.NONE, WT.NONE, ET.NEUTRAL, 0)
		),
		create_skill(
			"luna_moon_blessing", "Moonlight Aura",
			"Grants ATK +25% to all active allies for 3 turns.",
			SkillData.Category.BUFF, SkillData.TargetType.ALL_ALLIES,
			16, 0.0, 1, 0.95, 0.0, atk_up,
			AttackDefinition.create(DC.NONE, WT.NONE, ET.NEUTRAL, 0)
		),
	]
	roster.append(luna)

	# 6. Elf 06 — Stormblade (Fast / Slash / Lightning & Wind)
	var elf := CombatantData.new()
	elf.id = "elf_06"
	elf.display_name = "Elf 06"
	elf.class_name_label = "Stormblade"
	elf.role_summary = "Fast / Multi-hit (Slash / Lightning)"
	elf.level = 10
	elf.max_hp = 128
	elf.max_ap = 45
	elf.starting_ap = 22
	elf.atk = 27
	elf.def_stat = 13
	elf.mdef_stat = 16
	elf.mag = 18
	elf.spd = 32
	elf.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.WIND, 1)
	elf.accent_color = Color(0.96, 0.84, 0.28)
	elf.icon_symbol = "⚡"
	elf.ultimate_name = "Tempest Flurry"
	elf.ultimate_concept = "Lightning Combo"
	elf.skills = [
		create_skill(
			"elf_storm_slash", "Storm Flurry",
			"3 rapid Lightning/Slash strikes (0.65x ATK x3). Deals 2 Stagger on Weak.",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			14, 0.65, 3, 0.80, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.LIGHTNING, 2, false)
		),
		create_skill(
			"elf_gale_step", "Gale Cut",
			"Swift Wind/Slash blade (1.15x ATK) with very low CTB recovery delay.",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			9, 1.15, 1, 0.65, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.WIND, 1)
		),
	]
	roster.append(elf)

	# 7. Demon 07 — Mage (Magical + None + Fire / Ice)
	var demon := CombatantData.new()
	demon.id = "demon_07"
	demon.display_name = "Demon 07"
	demon.class_name_label = "Mage"
	demon.role_summary = "Magic DPS (Fire / Ice)"
	demon.level = 10
	demon.max_hp = 122
	demon.max_ap = 60
	demon.starting_ap = 30
	demon.atk = 14
	demon.def_stat = 12
	demon.mdef_stat = 22
	demon.mag = 34
	demon.spd = 22
	demon.basic_attack = AttackDefinition.create(DC.MAGICAL, WT.NONE, ET.FIRE, 1)
	demon.accent_color = Color(0.70, 0.36, 0.96)
	demon.icon_symbol = "✦"
	demon.ultimate_name = "Eclipse Nova"
	demon.ultimate_concept = "Powerful Magic AoE"
	var spd_down := create_status("spd_down", "Frost Slow", StatusEffectData.EffectType.DEBUFF_SPD, 0.25, 3, "SPD-", Color(0.55, 0.82, 1.0), true)
	demon.skills = [
		create_skill(
			"demon_void_bolt", "Inferno Bolt",
			"Focused Fire magic blast against one enemy (1.85x MAG, Fire).",
			SkillData.Category.MAGIC_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			14, 1.85, 1, 1.05, 0.0, null,
			AttackDefinition.create(DC.MAGICAL, WT.NONE, ET.FIRE, 2)
		),
		create_skill(
			"demon_abyss_wave", "Glacial Wave",
			"Ice Magic AoE hitting all enemies (1.25x MAG, Ice) and slowing SPD (-25%).",
			SkillData.Category.MAGIC_DAMAGE, SkillData.TargetType.ALL_ENEMIES,
			22, 1.25, 1, 1.20, 0.0, spd_down,
			AttackDefinition.create(DC.MAGICAL, WT.NONE, ET.ICE, 1)
		),
	]
	roster.append(demon)

	# 8. Wolf 08 — Berserker (Heavy Physical + Strike / Slash)
	var wolf := CombatantData.new()
	wolf.id = "wolf_08"
	wolf.display_name = "Wolf 08"
	wolf.class_name_label = "Berserker"
	wolf.role_summary = "Heavy DPS (Strike / Slash)"
	wolf.level = 10
	wolf.max_hp = 185
	wolf.max_ap = 35
	wolf.starting_ap = 18
	wolf.atk = 35
	wolf.def_stat = 15
	wolf.mdef_stat = 11
	wolf.mag = 10
	wolf.spd = 19
	wolf.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.NEUTRAL, 1)
	wolf.accent_color = Color(0.72, 0.46, 0.26)
	wolf.icon_symbol = "◆"
	wolf.ultimate_name = "Lunar Frenzy"
	wolf.ultimate_concept = "Berserker / Lunar Awakening"
	var howl_atk := create_status("howl_atk", "Feral Rage", StatusEffectData.EffectType.BUFF_ATK, 0.35, 3, "ATK+", Color(0.95, 0.56, 0.25), false)
	wolf.skills = [
		create_skill(
			"wolf_savage_cleave", "Savage Cleave",
			"Brutal heavy Slash/Earth strike (2.05x ATK) with slower recovery.",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			14, 2.05, 1, 1.25, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.EARTH, 2)
		),
		create_skill(
			"wolf_lunar_howl", "Lunar Howl",
			"Boosts own ATK by +35% for 3 turns.",
			SkillData.Category.BUFF, SkillData.TargetType.SELF,
			10, 0.0, 1, 0.80, 0.0, howl_atk,
			AttackDefinition.create(DC.NONE, WT.NONE, ET.NEUTRAL, 0)
		),
	]
	roster.append(wolf)

	return roster


static func create_enemy_catalog() -> Dictionary:
	var enemies := {}
	var DC := AttackDefinition.DamageCategory
	var WT := AttackDefinition.WeaponType
	var ET := AttackDefinition.ElementType

	# Moon Slime: High DEF, Low MDEF; Weak to Fire & Strike; Resists Pierce & Water
	var slime := CombatantData.new()
	slime.id = "moon_slime"
	slime.display_name = "Moon Slime"
	slime.class_name_label = "Slime"
	slime.role_summary = "Armored Slime (Low MDEF)"
	slime.level = 8
	slime.is_enemy = true
	slime.max_hp = 135
	slime.max_ap = 24
	slime.starting_ap = 12
	slime.atk = 21
	slime.def_stat = 18
	slime.mdef_stat = 6
	slime.mag = 16
	slime.spd = 19
	slime.max_stagger = 3
	slime.break_resistance = 0
	slime.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.NEUTRAL, 0)
	slime.weakness_profile = WeaknessProfile.create(
		[WT.STRIKE], [ET.FIRE],
		[WT.PIERCE], [ET.WATER]
	)
	slime.accent_color = Color(0.36, 0.82, 0.72)
	slime.icon_symbol = "●"
	slime.sprite_scale = Vector2(0.92, 0.82)
	slime.skills = [
		create_skill(
			"slime_acid_splash", "Acid Splash",
			"Corrosive Water splash (1.3x MAG).",
			SkillData.Category.MAGIC_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			10, 1.3, 1, 1.0, 0.0, null,
			AttackDefinition.create(DC.MAGICAL, WT.NONE, ET.WATER, 0)
		),
	]
	enemies[slime.id] = slime

	# Forest Goblin: Weak to Slash & Wind; Resists Earth
	var goblin := CombatantData.new()
	goblin.id = "forest_goblin"
	goblin.display_name = "Forest Goblin"
	goblin.class_name_label = "Raider"
	goblin.role_summary = "Fast Attacker"
	goblin.level = 9
	goblin.is_enemy = true
	goblin.max_hp = 145
	goblin.max_ap = 24
	goblin.starting_ap = 12
	goblin.atk = 25
	goblin.def_stat = 11
	goblin.mdef_stat = 13
	goblin.mag = 10
	goblin.spd = 24
	goblin.max_stagger = 3
	goblin.break_resistance = 0
	goblin.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.NEUTRAL, 0)
	goblin.weakness_profile = WeaknessProfile.create(
		[WT.SLASH], [ET.WIND],
		[], [ET.EARTH]
	)
	goblin.accent_color = Color(0.62, 0.78, 0.28)
	goblin.icon_symbol = "▲"
	goblin.sprite_scale = Vector2(0.95, 0.95)
	goblin.skills = [
		create_skill(
			"goblin_wild_slash", "Wild Slash",
			"Reckless double strike (0.75x ATK x2).",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			12, 0.75, 2, 1.05, 0.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.SLASH, ET.NEUTRAL, 0)
		),
	]
	enemies[goblin.id] = goblin

	# Shadow Stalker: Weak to Pierce & Lightning; Resists Ice
	var stalker := CombatantData.new()
	stalker.id = "shadow_stalker"
	stalker.display_name = "Shadow Stalker"
	stalker.class_name_label = "Night Beast"
	stalker.role_summary = "Debuffer / Striker"
	stalker.level = 10
	stalker.is_enemy = true
	stalker.max_hp = 160
	stalker.max_ap = 30
	stalker.starting_ap = 15
	stalker.atk = 27
	stalker.def_stat = 12
	stalker.mdef_stat = 18
	stalker.mag = 20
	stalker.spd = 27
	stalker.max_stagger = 3
	stalker.break_resistance = 0
	stalker.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.NEUTRAL, 0)
	stalker.weakness_profile = WeaknessProfile.create(
		[WT.PIERCE], [ET.LIGHTNING],
		[], [ET.ICE]
	)
	stalker.accent_color = Color(0.62, 0.34, 0.76)
	stalker.icon_symbol = "◆"
	stalker.sprite_scale = Vector2(1.0, 1.0)
	var chill := create_status("enemy_spd_down", "Shadow Chill", StatusEffectData.EffectType.DEBUFF_SPD, 0.20, 2, "SPD-", Color(0.75, 0.40, 0.90), true)
	stalker.skills = [
		create_skill(
			"stalker_night_fang", "Night Fang",
			"Shadow bite (1.35x ATK) that slows the target.",
			SkillData.Category.DEBUFF, SkillData.TargetType.SINGLE_ENEMY,
			14, 1.35, 1, 1.0, 8.0, chill,
			AttackDefinition.create(DC.PHYSICAL, WT.PIERCE, ET.ICE, 0)
		),
	]
	enemies[stalker.id] = stalker

	# Giant Frog (Boss): High Stagger (5), Weak to Pierce, Lightning, Ice; Resists Water & Strike
	var frog := CombatantData.new()
	frog.id = "giant_frog"
	frog.display_name = "Giant Frog"
	frog.class_name_label = "Swamp Boss"
	frog.role_summary = "Boss — High Stagger (5)"
	frog.level = 12
	frog.is_enemy = true
	frog.is_boss = true
	frog.max_hp = 580
	frog.max_ap = 50
	frog.starting_ap = 25
	frog.atk = 33
	frog.def_stat = 16
	frog.mdef_stat = 15
	frog.mag = 26
	frog.spd = 21
	frog.max_stagger = 5
	frog.break_resistance = 0
	frog.basic_attack = AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.NEUTRAL, 0)
	frog.weakness_profile = WeaknessProfile.create(
		[WT.PIERCE], [ET.LIGHTNING, ET.ICE],
		[WT.STRIKE], [ET.WATER]
	)
	frog.accent_color = Color(0.28, 0.74, 0.42)
	frog.icon_symbol = "♛"
	frog.sprite_scale = Vector2(1.45, 1.35)
	var frog_def_down := create_status("frog_slime", "Swamp Slime", StatusEffectData.EffectType.DEBUFF_DEF, 0.20, 2, "DEF-", Color(0.55, 0.88, 0.35), true)
	frog.skills = [
		create_skill(
			"frog_tongue_lash", "Tongue Lash",
			"Whips one hero (1.55x ATK) and delays their next turn.",
			SkillData.Category.PHYSICAL_DAMAGE, SkillData.TargetType.SINGLE_ENEMY,
			12, 1.55, 1, 1.0, 12.0, null,
			AttackDefinition.create(DC.PHYSICAL, WT.STRIKE, ET.NEUTRAL, 0)
		),
		create_skill(
			"frog_tidal_croak", "Tidal Croak",
			"Water shockwave hitting the whole party (1.10x MAG) and lowering DEF.",
			SkillData.Category.MAGIC_DAMAGE, SkillData.TargetType.ALL_ENEMIES,
			20, 1.10, 1, 1.20, 0.0, frog_def_down,
			AttackDefinition.create(DC.MAGICAL, WT.NONE, ET.WATER, 0)
		),
	]
	enemies[frog.id] = frog

	return enemies


static func create_default_items() -> Array[Dictionary]:
	var potion := ItemData.new()
	potion.id = "potion"
	potion.display_name = "Potion"
	potion.description = "Restores 75 HP to one living ally."
	potion.effect_kind = ItemData.EffectKind.HEAL_HP
	potion.target_type = ItemData.TargetType.SINGLE_ALLY
	potion.hp_amount = 75
	potion.ctb_delay_weight = 0.80

	var hi_potion := ItemData.new()
	hi_potion.id = "hi_potion"
	hi_potion.display_name = "Hi-Potion"
	hi_potion.description = "Restores 160 HP to one living ally."
	hi_potion.effect_kind = ItemData.EffectKind.HEAL_HP
	hi_potion.target_type = ItemData.TargetType.SINGLE_ALLY
	hi_potion.hp_amount = 160
	hi_potion.ctb_delay_weight = 0.85

	var ether := ItemData.new()
	ether.id = "ether"
	ether.display_name = "Moon Ether"
	ether.description = "Restores 25 AP to one living ally."
	ether.effect_kind = ItemData.EffectKind.RESTORE_AP
	ether.target_type = ItemData.TargetType.SINGLE_ALLY
	ether.ap_amount = 25
	ether.ctb_delay_weight = 0.80

	var revive := ItemData.new()
	revive.id = "phoenix_leaf"
	revive.display_name = "Crescent Leaf"
	revive.description = "Revives a KO'd ally with 60 HP."
	revive.effect_kind = ItemData.EffectKind.REVIVE
	revive.target_type = ItemData.TargetType.KO_ALLY
	revive.hp_amount = 60
	revive.ctb_delay_weight = 0.95

	return [
		{"item": potion, "count": 5},
		{"item": hi_potion, "count": 2},
		{"item": ether, "count": 3},
		{"item": revive, "count": 2},
	]


static func create_scenarios() -> Array[ScenarioData]:
	var s1 := ScenarioData.new()
	s1.id = "basic_battle"
	s1.title = "Basic Battle"
	s1.description = "3 enemies with distinct Weapon/Element Weaknesses & Stagger (3) to test Break + CTB."
	s1.enemy_ids = ["moon_slime", "forest_goblin", "shadow_stalker"]
	s1.is_sandbox = false
	s1.background_tint = Color(0.08, 0.11, 0.19)

	var s2 := ScenarioData.new()
	s2.id = "giant_frog"
	s2.title = "Giant Frog (Boss)"
	s2.description = "TCL Boss prototype: Giant Frog (5 Stagger, Weak: Pierce/Lightning/Ice) + Moon Slime."
	s2.enemy_ids = ["giant_frog", "moon_slime"]
	s2.is_sandbox = false
	s2.background_tint = Color(0.07, 0.14, 0.14)

	var s3 := ScenarioData.new()
	s3.id = "combat_sandbox"
	s3.title = "Combat Sandbox"
	s3.description = "Free testing arena — customize both your 8-hero party and enemy lineup."
	s3.enemy_ids = ["forest_goblin", "shadow_stalker"]
	s3.is_sandbox = true
	s3.background_tint = Color(0.11, 0.09, 0.18)

	return [s1, s2, s3]
