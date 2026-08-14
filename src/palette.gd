class_name Palette
extends RefCounted

const ABYSS: Color = Color("0a1526")
const DEEP_SEA: Color = Color("12294a")
const HULL: Color = Color("4a2e16")
const HULL_DARK: Color = Color("2a1810")

const GOLD: Color = Color("f5c542")
const GOLD_MID: Color = Color("e0a028")
const GOLD_SHADOW: Color = Color("8b5a16")
const GOLD_LIGHT: Color = Color("ffe9a0")

const PARCHMENT: Color = Color("fff4dc")
const MUTED: Color = Color("b9a88c")
const SEA_TEAL: Color = Color("3fa9c9")
const OCEAN: Color = Color("1e5f7a")

const GO: Color = Color("4caf3e")
const GO_LIGHT: Color = Color("6fcf4a")
const GO_DARK: Color = Color("2a7a1e")

const PERIL: Color = Color("e03b2e")
const PERIL_DARK: Color = Color("a8221a")
const PERIL_GLOW: Color = Color("ff2d20")

const NAV: Color = Color("2e7fd4")
const NAV_DARK: Color = Color("174e8c")

const RARE: Color = Color("7b3fa0")
const LOCKED: Color = Color("3a4658")

const GO_VARIANT: StringName = &"GoButton"
const PERIL_VARIANT: StringName = &"PerilButton"
const NAV_VARIANT: StringName = &"NavButton"
const TIDE_VARIANT: StringName = &"TideButton"
const RARE_VARIANT: StringName = &"RareButton"
const WOOD_VARIANT: StringName = &"WoodButton"
const GHOST_VARIANT: StringName = &"GhostButton"

const TITLE_VARIANT: StringName = &"TitleLabel"
const HEADING_VARIANT: StringName = &"HeadingLabel"
const VALUE_VARIANT: StringName = &"ValueLabel"
const GOLD_VARIANT: StringName = &"GoldLabel"
const MUTED_VARIANT: StringName = &"MutedLabel"
const DISCLAIMER_VARIANT: StringName = &"DisclaimerLabel"

const WELL_VARIANT: StringName = &"WellPanel"
const CARD_VARIANT: StringName = &"CardPanel"
const FRAME_VARIANT: StringName = &"FramePanel"
const ORNATE_VARIANT: StringName = &"OrnateTile"


static func tint_for_kind(kind: Reward.Kind) -> Color:
	match kind:
		Reward.Kind.COINS:
			return GOLD
		Reward.Kind.XP_BOOST:
			return RARE
		_:
			return SEA_TEAL
