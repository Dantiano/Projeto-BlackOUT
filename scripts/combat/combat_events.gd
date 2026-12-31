class_name CombatEvents
extends Node
## Local combat event hub inside CombatSystem (avoids adding new global Autoloads).

signal shot_processed(event: DamageEvent)
signal target_hit(event: DamageEvent)
signal target_eliminated(event: DamageEvent)
