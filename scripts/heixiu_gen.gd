class_name HeixiuGen
extends RefCounted
## 嘿咻战记口算题生成器（移植自 heixiu_generator.dart）：必定需要进位/借位。


static func next_problem(step: int = 0) -> Dictionary:
	var op := randi() % 4
	var hard := step >= 8
	if op == 0:
		var a := 0
		var b := 0
		while true:
			a = randi_range(35, 174) if hard else randi_range(15, 88)
			b = randi_range(26, 113) if hard else randi_range(16, 84)
			if (a % 10) + (b % 10) >= 10:
				break
		var total := a + b
		var ones := (a % 10) + (b % 10)
		return {
			"expr": "%d + %d = ?" % [a, b], "kind": "进位加", "answer": total,
			"tip": "个位 %d + %d = %d，向十位进 1，再算高位得 %d。" % [a % 10, b % 10, ones, total],
		}
	elif op == 1:
		var a := 0
		var b := 0
		while true:
			a = randi_range(60, 199) if hard else randi_range(32, 96)
			b = randi_range(23, 98) if hard else randi_range(14, 61)
			if a > b + 5 and (a % 10) < (b % 10):
				break
		var diff := a - b
		var borrow_ones := (a % 10) + 10 - (b % 10)
		return {
			"expr": "%d − %d = ?" % [a, b], "kind": "借位减", "answer": diff,
			"tip": "个位 %d 不够减 %d，借 1 当 10：%d − %d = %d，十位退 1 得 %d。" % [a % 10, b % 10, (a % 10) + 10, b % 10, borrow_ones, diff],
		}
	elif op == 2:
		var a := 0
		var b := 0
		while true:
			a = randi_range(16, 53) if hard else randi_range(13, 38)
			b = randi_range(3, 9)
			if (a % 10) * b >= 10:
				break
		var prod := a * b
		var o := (a % 10) * b
		var tens_part := (a / 10) * 10
		return {
			"expr": "%d × %d = ?" % [a, b], "kind": "进位乘", "answer": prod,
			"tip": "拆开算：%d×%d = %d，%d×%d = %d，相加得 %d。" % [tens_part, b, tens_part * b, a % 10, b, o, prod],
		}
	else:
		var b := 0
		var q := 0
		var a := 0
		while true:
			b = randi_range(3, 9)
			q = randi_range(12, 27) if hard else randi_range(12, 21)
			a = b * q
			if (a / 10) % b != 0 and a >= 36 and a <= 220:
				break
		var tens := a / 10
		var rem := tens % b
		var merged := rem * 10 + (a % 10)
		return {
			"expr": "%d ÷ %d = ?" % [a, b], "kind": "借位除", "answer": q,
			"tip": "高位 %d ÷ %d 余 %d，借给个位成 %d ÷ %d = %d，合起来是 %d。" % [tens, b, rem, merged, b, merged / b, q],
		}
