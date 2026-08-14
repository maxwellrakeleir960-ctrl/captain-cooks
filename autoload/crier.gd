extends Node

signal purse_changed(coins: int)
signal rank_advanced(rank: int, title: String)
signal xp_gained(amount: int, boosted: bool)
signal power_ups_changed(reveal: int, shield: int, skip: int)

signal voyage_begun(bet: int)
signal isle_revealed(result: StageResult)
signal treasure_banked(payout: int, multiplier: float)
signal voyage_sunk(peril_id: StringName, bet: int)

signal fleet_changed(berth: int, entry_id: StringName)
signal fleet_unlocked(berth: int, entry_id: StringName)
signal record_beaten(board: StringName, value: float)

signal daily_chest_claimed(reward: Reward)
signal daily_wheel_spun(reward: Reward)
signal options_changed()
signal log_reset()
