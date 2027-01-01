class_name MathJudge
extends RefCounted
## 旧版 math_judge.dart 的 GDScript 移植：分数、带分数、百分数、算式、连比判分与错因提示。


static func _re_sub(text: String, pattern: String, cb: Callable) -> String:
	var re := RegEx.new()
	if re.compile(pattern) != OK:
		return text
	var ms := re.search_all(text)
	if ms.is_empty():
		return text
	var out := ""
	var last := 0
	for m in ms:
		out += text.substr(last, m.get_start() - last)
		out += str(cb.call(m))
		last = m.get_end()
	out += text.substr(last)
	return out


static func _preprocess(raw: String) -> String:
	var s := raw.strip_edges()
	s = s.replace("＋", "+").replace("＝", "=").replace("：", ":").replace("％", "%")
	s = s.replace("。", ".").replace("²", "^2").replace("³", "^3").replace("一半", "1/2")
	s = _re_sub(s, "[－—–]", func(_m): return "-")
	s = _re_sub(s, "[×✕xX·]", func(_m): return "*")
	s = s.replace("÷", "/")
	s = _re_sub(s, "[（【\\[]", func(_m): return "(")
	s = _re_sub(s, "[）】\\]]", func(_m): return ")")
	s = _re_sub(s, "[，、；]", func(_m): return ",")
	s = _re_sub(s, "(\\d+)\\s*又\\s*(\\d+\\s*/\\s*\\d+)", func(m): return "(%s+%s)" % [m.get_string(1), m.get_string(2)])
	s = _re_sub(s, "(\\d+)\\s+(\\d+/\\d+)", func(m): return "(%s+%s)" % [m.get_string(1), m.get_string(2)])
	s = _re_sub(s, "√\\s*\\(([^)]+)\\)", func(m):
		var ev = safe_eval_expr(m.get_string(1))
		if ev != null and ev >= 0.0:
			return str(sqrt(ev))
		return "NaN"
	)
	s = _re_sub(s, "√\\s*(\\d+(?:\\.\\d+)?)", func(m):
		var v := float(m.get_string(1))
		if v >= 0.0:
			return str(sqrt(v))
		return "NaN"
	)
	s = _re_sub(s, "(\\d+(?:\\.\\d+)?)\\s*\\^\\s*(\\d+(?:\\.\\d+)?)", func(m):
		return str(pow(float(m.get_string(1)), float(m.get_string(2))))
	)
	return s


static func safe_eval_expr(expr_str: String, pi_val: float = PI):
	var s := _preprocess(expr_str)
	s = _re_sub(s, "\\s+", func(_m): return "")
	s = _re_sub(s, "(\\d)π", func(m): return "%s*%s" % [m.get_string(1), str(pi_val)])
	s = s.replace("π", str(pi_val))
	s = _re_sub(s, "(\\d)\\(", func(m): return "%s*(" % m.get_string(1))
	s = _re_sub(s, "\\)(\\d)", func(m): return ")*%s" % m.get_string(1))
	s = s.replace(")(", ")*(")
	var re := RegEx.new()
	re.compile("^[0-9.+\\-*/()%]+$")
	if re.search(s) == null:
		return null
	var re_digit := RegEx.new()
	re_digit.compile("[0-9]")
	if re_digit.search(s) == null:
		return null
	var parser := ExprParser.new(s)
	return parser.parse()


static func _token_to_num(tok: String, pi_val: float = PI):
	var t := _preprocess(tok).strip_edges()
	if t.contains(":"):
		var p := t.split(":")
		if p.size() == 2:
			var a = safe_eval_expr(p[0], pi_val)
			var b = safe_eval_expr(p[1], pi_val)
			if a != null and b != null and abs(b) > 1e-9:
				return float(a) / float(b)
	return safe_eval_expr(t, pi_val)


static func _parse_ratio_list(tok: String):
	var t := _preprocess(tok).strip_edges()
	if not t.contains(":"):
		return null
	var parts := t.split(":")
	if parts.size() < 2:
		return null
	var out: Array = []
	for p in parts:
		var v = safe_eval_expr(p.strip_edges())
		if v == null or not is_finite(float(v)):
			return null
		out.append(float(v))
	return out


static func _nums_match(u_val: float, t_tok: String) -> bool:
	for pi_v in [PI, 3.14]:
		var tv = _token_to_num(t_tok, pi_v)
		if tv == null:
			continue
		var tol: float = max(0.001, abs(float(tv)) * 0.008)
		if abs(u_val - float(tv)) <= tol:
			return true
		if t_tok.contains("%") and abs(u_val - float(tv) * 100.0) <= 0.05:
			return true
	return false


static func _extract_values(raw: String) -> Dictionary:
	var s := _preprocess(raw)
	var vals: Array = []
	var used_expr := false
	var expr_right_res_wrong := false
	var re_split := RegEx.new()
	re_split.compile("[,\\n;，；]")
	var segs: Array = []
	for seg in re_split.sub(s, "\u0001", true).split("\u0001"):
		var t := seg.strip_edges()
		if t != "":
			segs.append(t)
	for seg_v in segs:
		var seg: String = str(seg_v)
		if seg.contains("="):
			var parts: PackedStringArray = seg.split("=")
			var lhs := _re_sub(parts[0], "[^\\d.+\\-*/()%π]", func(_m): return "")
			var rhs := _re_sub(parts[parts.size() - 1], "[^\\d.+\\-*/()%π]", func(_m): return "")
			var lv = safe_eval_expr(lhs, PI)
			var lv314 = safe_eval_expr(lhs, 3.14)
			var rv = safe_eval_expr(rhs, PI)
			if lv != null and rv != null:
				used_expr = true
				var tol: float = max(0.001, abs(float(lv)) * 0.01)
				if abs(float(lv) - float(rv)) <= tol or (lv314 != null and abs(float(lv314) - float(rv)) <= tol):
					vals.append(float(rv))
				else:
					vals.append(float(lv))
					expr_right_res_wrong = true
				continue
		var clean_math := _re_sub(seg, "[^\\d.+\\-*/()%π:]", func(_m): return "")
		if clean_math != "" and not clean_math.contains(":") and _has_op(clean_math):
			var ev = safe_eval_expr(clean_math, PI)
			if ev != null:
				used_expr = true
				vals.append(float(ev))
				continue
		var re_m := RegEx.new()
		re_m.compile("\\d+(?:\\.\\d+)?(?::\\d+(?:\\.\\d+)?){2,}|\\d+(?:\\.\\d+)?:\\d+(?:\\.\\d+)?|\\d+(?:\\.\\d+)?/\\d+(?:\\.\\d+)?|\\d+(?:\\.\\d+)?%|\\d+(?:\\.\\d+)?π|\\d+(?:\\.\\d+)?")
		for m in re_m.search_all(seg):
			var tv = _token_to_num(m.get_string())
			if tv != null:
				vals.append(float(tv))
	return {"vals": vals, "used_expr": used_expr, "expr_right_res_wrong": expr_right_res_wrong}


static func _has_op(s: String) -> bool:
	return s.contains("+") or s.contains("-") or s.contains("*") or s.contains("/")


static func eval_choice(pick_letter: String, q: Dictionary) -> Dictionary:
	var pick := pick_letter.strip_edges().to_upper()
	if pick != "":
		pick = pick[0]
	var judge: Dictionary = q.get("judge", {})
	var target := str(judge.get("ans", "")).strip_edges().to_upper()
	var ok := pick == target
	var correct_opt := target
	var opts: Array = q.get("opts", [])
	for o in opts:
		if str(o).to_upper().begins_with(target + "."):
			correct_opt = str(o)
			break
	return {
		"ok": ok, "bonus_crit": false,
		"tag": "精准命中" if ok else "选项有误",
		"msg": "一击必中，思路清晰！" if ok else "你选择了 %s，正确选项应为「%s」。" % [pick, correct_opt],
	}


static func _parse_time_hm(tok: String):
	var t := tok.strip_edges().replace("：", ":")
	var re := RegEx.new()
	re.compile("^(\\d{1,2}):(\\d{2})$")
	var m := re.search(t)
	if m == null:
		return null
	var hh := int(m.get_string(1))
	var mm := int(m.get_string(2))
	if hh < 0 or hh > 23 or mm < 0 or mm > 59:
		return null
	return Vector2i(hh, mm)


static func eval_single(raw_val: String, target_tok: String, is_time: bool = false) -> Dictionary:
	var clean := raw_val.strip_edges()
	if clean == "":
		return {"ok": false, "reason": "这一空还没有填写答案或算式。", "used_expr": false}
	if is_time:
		var u_tm = _parse_time_hm(clean)
		var t_tm = _parse_time_hm(target_tok)
		if u_tm == null:
			return {"ok": false, "reason": "请按时刻格式填写（如 %s）。" % target_tok, "used_expr": false}
		var ok_t: bool = (t_tm != null and u_tm == t_tm)
		return {"ok": ok_t, "reason": "" if ok_t else "时刻不对，你填写的是「%s」，正确时刻应为 %s。" % [clean, target_tok], "used_expr": false}
	var t_rat = _parse_ratio_list(target_tok)
	if t_rat != null and t_rat.size() >= 3:
		var u_rat = _parse_ratio_list(clean)
		if u_rat == null or u_rat.size() != t_rat.size():
			return {"ok": false, "reason": "请按连比格式填写（如 %s）。" % target_tok, "used_expr": false}
		var base: float = 1.0 if t_rat[0] == 0 else float(u_rat[0]) / float(t_rat[0])
		var ok := base > 0.0
		if ok:
			for i in t_rat.size():
				if abs(float(u_rat[i]) - float(t_rat[i]) * base) > 0.01:
					ok = false
					break
		return {"ok": ok, "reason": "" if ok else "连比关系不对，你填写的是「%s」，正确连比应为 %s。" % [clean, target_tok], "used_expr": false}
	var ex := _extract_values(clean)
	var vals: Array = ex["vals"]
	if vals.is_empty():
		return {"ok": false, "reason": "未识别到有效数值或算式（你输入了「%s」），请使用下方符号键盘填写。" % clean, "used_expr": false}
	var hit := false
	for v in vals:
		if _nums_match(float(v), target_tok):
			hit = true
			break
	if hit:
		if ex["expr_right_res_wrong"]:
			return {"ok": false, "reason": "算式思路列对了！但等号后面的得数算错了，请复算最后一步。", "used_expr": true}
		return {"ok": true, "reason": "", "used_expr": ex["used_expr"]}
	var got: float = float(vals[vals.size() - 1])
	var t_num = _token_to_num(target_tok)
	var got_str := str(snapped(got, 0.0001))
	var hint := "你算出/填写的结果是 %s，正确答案应为 %s。" % [got_str, target_tok]
	if t_num != null:
		var tn := float(t_num)
		if abs(got * 100.0 - tn) < 0.15:
			hint += "（提示：差了 100 倍，注意百分数 %% 的换算！）"
		elif abs(got / 100.0 - tn) < 0.01 and abs(tn) >= 0.01:
			hint += "（提示：多乘了 100 倍，注意是否需要百分号 %%！）"
		elif abs(got + tn) < 0.05 and abs(tn) > 0.01:
			hint += "（提示：数值接近，但正负号可能写反了！）"
		elif abs(got - tn) <= max(2.0, abs(tn) * 0.15):
			hint += "（提示：很接近了，请检查最后一步加减乘除或四舍五入！）"
	return {"ok": false, "reason": hint, "used_expr": ex["used_expr"]}


static func eval_single_question(raw: String, q: Dictionary) -> Dictionary:
	var clean := raw.strip_edges()
	if clean == "":
		return {"ok": false, "bonus_crit": false, "tag": "未作答", "msg": "请先输入你的答案或算式！"}
	var judge: Dictionary = q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	var kws: Array = judge.get("kws", [])
	if not targets.is_empty():
		if targets.size() == 1:
			var is_time := str(q.get("input_format", "")) == "time"
			var r := eval_single(clean, str(targets[0]), is_time)
			var ok: bool = r["ok"]
			return {
				"ok": ok, "bonus_crit": ok and r["used_expr"],
				"tag": ("算式暴击" if r["used_expr"] else "精准命中") if ok else "答案有误",
				"msg": ("算式求值完全等价于 %s，触发暴击！" % targets[0]) if ok and r["used_expr"] else (("时刻正确，精准破盾！" if is_time else "数值正确，精准破盾！") if ok else r["reason"]),
			}
		var ex := _extract_values(clean)
		var hits := 0
		for t in targets:
			var matched := false
			for v in ex["vals"]:
				if _nums_match(float(v), str(t)):
					matched = true
					break
			if matched:
				hits += 1
		var ok2 := hits == targets.size()
		return {
			"ok": ok2, "bonus_crit": ok2 and ex["used_expr"],
			"tag": "多维命中" if ok2 else "部分遗漏",
			"msg": "关键数值全部命中！" if ok2 else "已命中 %d/%d 个关键数值，请对照解析检查。" % [hits, targets.size()],
		}
	var hit_kws := 0
	for k in kws:
		if clean.contains(str(k)):
			hit_kws += 1
	var ok3: bool = not kws.is_empty() and hit_kws >= maxi(1, int(ceil(float(kws.size()) * 0.5)))
	return {
		"ok": ok3, "bonus_crit": false,
		"tag": "语义通过" if ok3 else "要点未命中",
		"msg": "核心结论匹配成功！" if ok3 else "回答不够完整或未命中关键结论，请查看下方解析。",
	}


static func eval_parts(values: Array, q: Dictionary) -> Dictionary:
	var judge: Dictionary = q.get("judge", {})
	var targets: Array = judge.get("targets", [])
	var labels: Array = q.get("input_labels", [])
	var parts: Array = []
	var any_expr := false
	var ok_count := 0
	var unordered := str(q.get("id", "")) == "KP07-B-10"
	if unordered and targets.size() == 2:
		var v0 := str(values[0]) if values.size() > 0 else ""
		var v1 := str(values[1]) if values.size() > 1 else ""
		var direct_ok: bool = bool(eval_single(v0, str(targets[0]))["ok"]) and bool(eval_single(v1, str(targets[1]))["ok"])
		var swap_ok: bool = bool(eval_single(v0, str(targets[1]))["ok"]) and bool(eval_single(v1, str(targets[0]))["ok"])
		var use_targets: Array = [str(targets[1]), str(targets[0])] if (swap_ok and not direct_ok) else [str(targets[0]), str(targets[1])]
		for i in 2:
			var vi := str(values[i]) if i < values.size() else ""
			var ri := eval_single(vi, str(use_targets[i]))
			if ri["used_expr"]:
				any_expr = true
			if ri["ok"]:
				ok_count += 1
			var lbl := str(labels[i]) if i < labels.size() else "（%d）" % (i + 1)
			parts.append({"label": lbl, "ok": ri["ok"], "reason": ri["reason"], "target": str(use_targets[i])})
	else:
		for i in targets.size():
			var v := str(values[i]) if i < values.size() else ""
			var r := eval_single(v, str(targets[i]))
			if r["used_expr"]:
				any_expr = true
			if r["ok"]:
				ok_count += 1
			var lbl := str(labels[i]) if i < labels.size() else "（%d）" % (i + 1)
			parts.append({"label": lbl, "ok": r["ok"], "reason": r["reason"], "target": str(targets[i])})
	var all_ok := ok_count == targets.size()
	var fail_msgs: Array = []
	for p in parts:
		if not p["ok"]:
			fail_msgs.append("• %s：%s" % [p["label"], p["reason"]])
	return {
		"ok": all_ok, "bonus_crit": all_ok and any_expr,
		"tag": ("全对·算式暴击" if any_expr else "全部小问正确") if all_ok else "对 %d/%d 问" % [ok_count, targets.size()],
		"msg": ("太强了！全部 %d 个小问一次命中！" % targets.size()) if all_ok else "\n".join(fail_msgs),
		"parts": parts,
	}


class ExprParser:
	var s: String
	var pos := 0

	func _init(text: String) -> void:
		s = text
		pos = 0

	func peek() -> String:
		return s[pos] if pos < s.length() else ""

	func parse():
		var res = parse_expr()
		if pos != s.length() or res == null or not is_finite(float(res)):
			return null
		return res

	func parse_expr():
		var val = parse_term()
		while peek() == "+" or peek() == "-":
			var op := s[pos]
			pos += 1
			var r = parse_term()
			if val == null or r == null:
				return null
			val = (float(val) + float(r)) if op == "+" else (float(val) - float(r))
		return val

	func parse_term():
		var val = parse_factor()
		while peek() == "*" or peek() == "/":
			var op := s[pos]
			pos += 1
			var r = parse_factor()
			if val == null or r == null:
				return null
			if op == "/":
				if abs(float(r)) < 1e-12:
					return null
				val = float(val) / float(r)
			else:
				val = float(val) * float(r)
		return val

	func parse_factor():
		if peek() == "+":
			pos += 1
			return parse_factor()
		if peek() == "-":
			pos += 1
			var v = parse_factor()
			return null if v == null else -float(v)
		var val = null
		if peek() == "(":
			pos += 1
			val = parse_expr()
			if peek() != ")":
				return null
			pos += 1
		else:
			var start := pos
			while pos < s.length() and ((s[pos] >= "0" and s[pos] <= "9") or s[pos] == "."):
				pos += 1
			if pos == start:
				return null
			var sub := s.substr(start, pos - start)
			if not sub.is_valid_float():
				return null
			val = float(sub)
		while peek() == "%":
			pos += 1
			val = float(val) / 100.0
		return val
