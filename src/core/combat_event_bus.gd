class_name CombatEventBus
extends RefCounted
## Central decoupled event bus for combat telemetry, UX hooks, and future Phase 2/3 gimmicks.

signal weakness_hit(actor: CombatantState, target: CombatantState, attack: AttackDefinition, matched_layers: Array)
signal stagger_damaged(target: CombatantState, amount: int, remaining: int, max_stagger: int)
signal break_triggered(actor: CombatantState, target: CombatantState, ctb_delay_added: float)
signal break_recovered(unit: CombatantState, restored_stagger: int)
signal ctb_delayed(unit: CombatantState, delay_amount: float, reason: String)
