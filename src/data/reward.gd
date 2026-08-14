class_name Reward
extends Resource

enum Kind { COINS, REVEAL, SHIELD, SKIP, XP_BOOST }

@export var kind: Kind = Kind.COINS
@export var amount: int = 100
@export var weight: int = 10
@export var label: String = "100 Gold Coins"
@export var icon_path: String = "res://art/ui/coin.png"


func is_coins() -> bool:
	return kind == Kind.COINS


func is_power_up() -> bool:
	return kind == Kind.REVEAL or kind == Kind.SHIELD or kind == Kind.SKIP


func power_up_key() -> StringName:
	match kind:
		Kind.REVEAL:
			return &"reveal"
		Kind.SHIELD:
			return &"shield"
		Kind.SKIP:
			return &"skip"
		_:
			return &""


func describe() -> String:
	match kind:
		Kind.COINS:
			return "%s Gold Coins" % Purse.pretty(amount)
		Kind.REVEAL:
			return "%d Reveal" % amount
		Kind.SHIELD:
			return "%d Shield" % amount
		Kind.SKIP:
			return "%d Skip" % amount
		Kind.XP_BOOST:
			return "2x XP for %d minutes" % amount
		_:
			return label
