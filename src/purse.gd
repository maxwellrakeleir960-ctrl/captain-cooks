class_name Purse
extends RefCounted


static func pretty(amount: int) -> String:
	var negative: bool = amount < 0
	var digits: String = str(absi(amount))
	var grouped: String = ""
	var placed: int = 0

	for i in range(digits.length() - 1, -1, -1):
		grouped = digits[i] + grouped
		placed += 1
		if placed % 3 == 0 and i > 0:
			grouped = "," + grouped

	if negative:
		return "-" + grouped
	return grouped


static func pretty_multiplier(value: float) -> String:
	return "%.1fx" % value
