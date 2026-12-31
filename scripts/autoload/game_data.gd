extends Node
## 静态配置：六界、四角色、怪物、装备、图鉴、成就、签到与宝箱。

const VERSION := "1.0.0"

const WORLD_ORDER := ["数字王国", "速度世界", "规律森林", "空间城堡", "逻辑迷宫", "易错试炼塔"]

const WORLD_COLORS := {
	"数字王国": Color(0.078, 0.722, 0.651),
	"速度世界": Color(0.220, 0.741, 0.973),
	"规律森林": Color(0.290, 0.871, 0.502),
	"空间城堡": Color(0.655, 0.545, 0.980),
	"逻辑迷宫": Color(0.984, 0.749, 0.141),
	"易错试炼塔": Color(0.984, 0.443, 0.522),
}

const WORLD_BG := {
	"数字王国": "bg_arena_jade.jpg",
	"速度世界": "bg_arena_jade.jpg",
	"规律森林": "bg_arena_bamboo.jpg",
	"空间城堡": "bg_arena_bamboo.jpg",
	"逻辑迷宫": "bg_arena_sky.jpg",
	"易错试炼塔": "bg_arena_sky.jpg",
}

const WORLD_MONSTER := {
	"数字王国": "fox",
	"速度世界": "fox",
	"规律森林": "golem",
	"空间城堡": "golem",
	"逻辑迷宫": "dragon",
	"易错试炼塔": "dragon",
}

const WORLD_DESC := {
	"数字王国": "百分数、分数与比值的国度，九尾狐用“单位 1”的偷换术设下重重陷阱。",
	"速度世界": "行程与工程的速度试炼，在翡翠云山间追及、相遇、合作破题。",
	"规律森林": "竹林深处藏着枚举与搭配的规律，机关兽守着每一条数列。",
	"空间城堡": "长方体、圆柱与切割的立体世界，看透长宽高方能破门。",
	"逻辑迷宫": "鸡兔同笼、盈亏与平均数，苍灵龙用逻辑迷雾考验旅人。",
	"易错试炼塔": "分数意义、植树模型与圆的周长面积，塔顶是终极易错考验。",
}

const HERO_ORDER := ["xiaohei_human", "xiaohei_cat", "wuxian", "luye"]

const HEROES := {
	"xiaohei_human": {
		"idle_sheet": "anim/xiaohei_human_idle_anim.png", "idle_frames": 12,
		"win_sheet": "anim/xiaohei_human_win_anim.png", "win_frames": 12,
		"hit_sheet": "anim/xiaohei_human_hit_anim.png", "hit_frames": 6,
		"guard_sheet": "anim/xiaohei_human_guard_anim.png", "guard_frames": 8,
		"name": "小黑（人形态）", "short": "小黑·人", "title": "空间系猫妖灵童",
		"element": "空间 · 灵影",
		"skill": "空间传送 · 黑咻瞬狱",
		"skill_desc": "双步火影跑突进，开启空间传送门碎盾，接腾空飞踢与掌印收尾。",
		"ult": "领域展开 · 空间瞬狱",
		"ult_quote": "在我的领域里，谁都躲不开！",
		"ult_desc": "升起翡翠空间坐标阵，6 座传送门星阵连闪七斩并震碎结界。",
		"tagline": "高机动双帧火影跑冲刺，传送门闪袭、飞踢与掌印连招。",
		"accent": Color(0.133, 0.773, 0.369), "accent2": Color(0.369, 0.918, 0.831),
		"idle": "xiaohei_human_idle.png", "run": "xiaohei_human_run_strip.png", "run_frames": 8,
		"charge": "xiaohei_human_charge.png",
		"guard": "xiaohei_human_guard.png",
		"action": "xiaohei_human_cast.png", "action2": "xiaohei_human_kick.png",
		"hurt": "xiaohei_human_hurt.png", "ult_img": "ult_xiaohei_human.png",
		"ult_bg": "ult_bg_xiaohei.jpg", "battle_scale": 0.96,
		"atk": 34, "hp": 5, "crit": 18, "cost": 0, "voice": "xh",
	},
	"xiaohei_cat": {
		"idle_sheet": "anim/xiaohei_cat_idle_anim.png", "idle_frames": 12,
		"win_sheet": "anim/xiaohei_cat_win_anim.png", "win_frames": 12,
		"hit_sheet": "anim/xiaohei_cat_hit_anim.png", "hit_frames": 6,
		"guard_sheet": "", "guard_frames": 0,
		"name": "小黑（猫形态）", "short": "小黑·猫", "title": "灵动黑猫本体",
		"element": "灵影 · 狂化",
		"skill": "疾奔分身 · Z 字猛扑",
		"skill_desc": "四足高速飞奔蓄势，Z 字残影三连猫爪扑击并踩头借力回跳。",
		"ult": "真身觉醒 · 巨大化猫妖",
		"ult_quote": "喵呜……不许欺负我师父！",
		"ult_desc": "召唤雷霆与黑咻风暴，真身巨大化降临，三道翠白巨爪撕裂全屏。",
		"tagline": "敏捷闪避与暴击担当，奥义唤醒震撼的巨大化黑猫真身。",
		"accent": Color(0.290, 0.871, 0.502), "accent2": Color(0.992, 0.878, 0.278),
		"idle": "xiaohei_cat_idle.png", "run": "xiaohei_cat_run_strip.png", "run_frames": 8,
		"charge": "xiaohei_cat_pounce.png",
		"guard": "",
		"action": "xiaohei_cat_pounce.png", "action2": "xiaohei_cat_happy.png",
		"hurt": "xiaohei_cat_idle.png", "ult_img": "ult_xiaohei_giant.png",
		"ult_bg": "ult_bg_giant.jpg", "battle_scale": 0.72,
		"atk": 36, "hp": 5, "crit": 24, "cost": 120, "voice": "xc",
	},
	"wuxian": {
		"idle_sheet": "anim/wuxian_idle_anim.png", "idle_frames": 12,
		"win_sheet": "anim/wuxian_win_anim.png", "win_frames": 12,
		"hit_sheet": "anim/wuxian_hit_anim.png", "hit_frames": 6,
		"guard_sheet": "", "guard_frames": 0,
		"name": "无限", "short": "无限", "title": "御金系宗师",
		"element": "御金 · 空间",
		"skill": "御金化刃 · 银枪贯破",
		"skill_desc": "长发广袖疾驰中凝聚液态银环化刃齐射，再凝巨型银枪贯破敌盾。",
		"ult": "空间吞噬 · 万物归虚",
		"ult_quote": "虚空归寂，御金破阵。",
		"ult_desc": "展开旋转黑洞吞噬碎石与灵力，奇点坍缩后引爆蓝白超新星冲击波。",
		"tagline": "高攻击破盾宗师，驾驭液态金属与空间吞噬奥义。",
		"accent": Color(0.376, 0.647, 0.980), "accent2": Color(0.878, 0.949, 0.996),
		"idle": "wuxian_idle.png", "run": "wuxian_run_strip.png", "run_frames": 8,
		"charge": "wuxian_cast.png",
		"guard": "",
		"action": "wuxian_cast.png", "action2": "wuxian_attack.png",
		"hurt": "wuxian_idle.png", "ult_img": "ult_wuxian.png",
		"ult_bg": "ult_bg_wuxian.jpg", "battle_scale": 1.06,
		"atk": 40, "hp": 5, "crit": 16, "cost": 420, "voice": "wx",
	},
	"luye": {
		"idle_sheet": "anim/luye_idle_anim.png", "idle_frames": 12,
		"win_sheet": "anim/luye_win_anim.png", "win_frames": 12,
		"hit_sheet": "anim/luye_hit_anim.png", "hit_frames": 6,
		"guard_sheet": "anim/luye_guard_anim.png", "guard_frames": 8,
		"name": "鹿野", "short": "鹿野", "title": "追毫系执行者",
		"element": "御金 · 追毫",
		"skill": "御金追毫 · 琼圆封界",
		"skill_desc": "八帧战术火影跑发射追毫银丝锁定，结成 3D 球笼接回旋踢绝杀。",
		"ult": "追毫 · 锁魂绝界",
		"ult_quote": "追毫已锁定，无处可逃。",
		"ult_desc": "十六道青金追毫丝交织八角封阵，准星由红转金瞬间爆裂绞杀。",
		"tagline": "高奥义充能与锁敌控场专家，八帧火影跑与格挡姿势齐备。",
		"accent": Color(0.220, 0.741, 0.973), "accent2": Color(0.984, 0.749, 0.141),
		"idle": "luye_idle.png", "run": "luye_run_strip.png", "run_frames": 8,
		"charge": "luye_charge.png",
		"guard": "luye_guard.png",
		"action": "luye_cast.png", "action2": "luye_kick.png",
		"hurt": "luye_hurt.png", "ult_img": "ult_luye.png",
		"ult_bg": "ult_bg_luye.jpg", "battle_scale": 1.04,
		"atk": 37, "hp": 5, "crit": 22, "cost": 260, "voice": "ly",
	},
}

const MONSTERS := {
	"fox": {
		"idle_sheet": "anim/mon_fox_idle_anim.png", "idle_frames": 10,
		"name": "迷雾九尾狐", "title": "幻率之主",
		"desc": "栖息在翡翠云山间的狐妖，最擅长用偷换“单位 1”与折扣陷阱迷惑旅人。",
		"asset": "mon_fox.png", "ult_art": "ult_bg_giant.jpg", "glow": Color(0.753, 0.518, 0.988),
	},
	"golem": {
		"idle_sheet": "anim/mon_golem_idle_anim.png", "idle_frames": 10,
		"name": "玄青机关兽", "title": "几何守卫",
		"desc": "镇守金辉竹林与空间城堡的古老机关，唯有看透长宽高与规律者方能击破。",
		"asset": "mon_golem.png", "ult_art": "ult_bg_xiaohei.jpg", "glow": Color(0.204, 0.827, 0.600),
	},
	"dragon": {
		"idle_sheet": "anim/mon_dragon_idle_anim.png", "idle_frames": 10,
		"name": "星渊苍灵龙", "title": "天穹终极首领",
		"desc": "盘踞于极光星渊之巅的苍龙，掌管逻辑迷宫与易错试炼塔的终极考验。",
		"asset": "mon_dragon.png", "ult_art": "ult_bg_wuxian.jpg", "glow": Color(0.220, 0.741, 0.973),
	},
}

const GEAR := {
	"w_abacus": {"slot": "weapon", "name": "翠玉算盘", "rarity": "rare", "desc": "签到或宝箱获取", "atk": 8, "crit": 4, "ult": 0, "hp": 0, "glyph": "算", "color": Color(0.204, 0.827, 0.600)},
	"w_silver_lance": {"slot": "weapon", "name": "御金银锋", "rarity": "epic", "desc": "开启秘银宝箱概率获得", "atk": 16, "crit": 6, "ult": 0, "hp": 0, "glyph": "锋", "color": Color(0.376, 0.647, 0.980)},
	"w_star_ruler": {"slot": "weapon", "name": "星渊量天尺", "rarity": "legend", "desc": "传说金箱或集星奖励", "atk": 26, "crit": 10, "ult": 6, "hp": 0, "glyph": "尺", "color": Color(0.984, 0.749, 0.141)},
	"a_bamboo_cloak": {"slot": "armor", "name": "青竹灵衣", "rarity": "rare", "desc": "签到或木灵宝箱获取", "atk": 0, "crit": 0, "ult": 0, "hp": 1, "glyph": "衣", "color": Color(0.290, 0.871, 0.502)},
	"a_cloud_robe": {"slot": "armor", "name": "流云仙袍", "rarity": "epic", "desc": "秘银宝箱获取", "atk": 0, "crit": 0, "ult": 8, "hp": 1, "glyph": "袍", "color": Color(0.220, 0.741, 0.973)},
	"a_jade_mail": {"slot": "armor", "name": "玄玉护甲", "rarity": "legend", "desc": "传说金箱获取", "atk": 8, "crit": 0, "ult": 0, "hp": 2, "glyph": "甲", "color": Color(0.992, 0.878, 0.278)},
	"c_heixiu_bell": {"slot": "charm", "name": "黑咻灵铃", "rarity": "rare", "desc": "默认赠送", "atk": 0, "crit": 0, "ult": 6, "hp": 0, "glyph": "铃", "color": Color(0.369, 0.918, 0.831)},
	"c_compass": {"slot": "charm", "name": "追毫罗盘", "rarity": "epic", "desc": "第 6 天签到或秘银箱", "atk": 0, "crit": 10, "ult": 10, "hp": 0, "glyph": "盘", "color": Color(0.753, 0.518, 0.988)},
	"c_domain_seal": {"slot": "charm", "name": "空间领域印", "rarity": "legend", "desc": "传说金箱获取", "atk": 14, "crit": 12, "ult": 14, "hp": 0, "glyph": "印", "color": Color(0.984, 0.443, 0.522)},
}

const GEAR_SLOTS := ["weapon", "armor", "charm"]
const GEAR_SLOT_NAMES := {"weapon": "武器", "armor": "护甲", "charm": "法宝"}
const RARITY_NAMES := {"rare": "稀有", "epic": "史诗", "legend": "传说"}
const RARITY_COLORS := {
	"rare": Color(0.290, 0.871, 0.502),
	"epic": Color(0.376, 0.647, 0.980),
	"legend": Color(0.984, 0.749, 0.141),
}

const FORMULAS := [
	{"id": "f1", "world": "数字王国", "title": "单位“1”与量率对应", "formula": "部分量 ÷ 对应百分率 = 单位“1”", "tip": "紧盯“比 / 是 / 占”后面的词；遇到“剩下的”说明单位 1 已切换！", "color": Color(0.078, 0.722, 0.651)},
	{"id": "f2", "world": "数字王国", "title": "分数与比值转化", "formula": "a : b = a ÷ b = a/b", "tip": "化简比结果仍是“比”（如 5:6），求比值是“数”（如 5/6）。", "color": Color(0.176, 0.831, 0.749)},
	{"id": "f3", "world": "速度世界", "title": "行程相遇与追及", "formula": "相遇时间 = 路程和 ÷ 速度和\n追及时间 = 路程差 ÷ 速度差", "tip": "先把时间与距离单位统一（米/分 或 千米/时）。", "color": Color(0.220, 0.741, 0.973)},
	{"id": "f4", "world": "规律森林", "title": "枚举与搭配原理", "formula": "加法分类，乘法分步\n单循环场数 = n×(n−1)÷2", "tip": "按从大到小或固定首位顺序枚举，做到不重不漏！", "color": Color(0.290, 0.871, 0.502)},
	{"id": "f5", "world": "空间城堡", "title": "长方体与圆柱体积", "formula": "V = S底 × h\nV圆柱 = πr²h", "tip": "木箱装正方体不能直接除总体积，要长宽高分别取整相乘！", "color": Color(0.655, 0.545, 0.980)},
	{"id": "f6", "world": "逻辑迷宫", "title": "鸡兔同笼假设法", "formula": "兔 = (总脚 − 2×总头) ÷ (4 − 2)", "tip": "先把全部假设成脚少的一方，再用总差 ÷ 单只差！", "color": Color(0.984, 0.749, 0.141)},
	{"id": "f7", "world": "易错试炼塔", "title": "盈亏与植树模型", "formula": "人数 = 盈亏总差 ÷ 分配单差\n两端都栽：棵数 = 间隔 + 1", "tip": "一盈一亏相加，两盈或两亏相减，画线段图最不容易错！", "color": Color(0.984, 0.443, 0.522)},
]

const ACHIEVEMENTS := [
	{"id": "a_ans10", "title": "初露锋芒", "desc": "累计答对 10 道题目", "glyph": "芽", "reward_coins": 80, "reward_gems": 5, "metric": "total_correct", "target": 10, "color": Color(0.290, 0.871, 0.502)},
	{"id": "a_ans50", "title": "神机妙算", "desc": "累计答对 50 道题目", "glyph": "算", "reward_coins": 240, "reward_gems": 15, "metric": "total_correct", "target": 50, "color": Color(0.220, 0.741, 0.973)},
	{"id": "a_combo5", "title": "行云流水", "desc": "达成 5 连击", "glyph": "流", "reward_coins": 100, "reward_gems": 6, "metric": "best_combo", "target": 5, "color": Color(0.976, 0.573, 0.235)},
	{"id": "a_combo10", "title": "无双剑意", "desc": "达成 10 连击", "glyph": "剑", "reward_coins": 260, "reward_gems": 18, "metric": "best_combo", "target": 10, "color": Color(0.992, 0.878, 0.278)},
	{"id": "a_formula5", "title": "算式宗师", "desc": "用完整算式触发暴击 5 次", "glyph": "式", "reward_coins": 150, "reward_gems": 10, "metric": "formula_crits", "target": 5, "color": Color(0.655, 0.545, 0.980)},
	{"id": "a_stars9", "title": "星图初探", "desc": "累计集齐 9 颗关卡星", "glyph": "星", "reward_coins": 160, "reward_gems": 10, "metric": "total_stars", "target": 9, "color": Color(0.984, 0.749, 0.141)},
	{"id": "a_stars30", "title": "星渊征服者", "desc": "累计集齐 30 颗关卡星", "glyph": "冠", "reward_coins": 500, "reward_gems": 35, "metric": "total_stars", "target": 30, "color": Color(0.961, 0.620, 0.043)},
	{"id": "a_checkin3", "title": "勤学不辍", "desc": "累计签到 3 天", "glyph": "签", "reward_coins": 120, "reward_gems": 8, "metric": "checkin_count", "target": 3, "color": Color(0.369, 0.918, 0.831)},
	{"id": "a_chest5", "title": "寻宝达人", "desc": "累计开启 5 个灵秘宝箱", "glyph": "宝", "reward_coins": 180, "reward_gems": 12, "metric": "opened_chests", "target": 5, "color": Color(0.957, 0.447, 0.714)},
]

const CODEX_CHARACTERS := [
	{"id": "ch_xiaohei", "name": "小黑（罗小黑）", "tag": "主角 · 全系列", "ability": "空间系 · 双灵质空间", "faction": "妖灵会馆 / 无限弟子", "desc": "天真善良又勇敢坚定的小猫妖，拥有极其罕见的双灵质空间（传送与领域）。经历流浪与成长后，拜无限为师，立志用自己的方式守护人类与妖精的和平。", "quote": "在我的领域里，谁都躲不开！", "asset": "res://assets/characters_v2/xiaohei_human/skins/classic_front_512.png", "ult_art": "ult_xiaohei_human.png", "glyph": "黑", "color": Color(0.290, 0.871, 0.502), "gallery": ["res://assets/characters_v2/xiaohei_human/skins/classic_front_512.png", "res://assets/characters_v2/xiaohei_human/skins/skin_dragontee_front_512.png", "res://assets/characters_v2/xiaohei_human/skins/awakening_whitehair_front_512.png", "ult_xiaohei_human.png", "ult_xiaohei_cat.png", "xiaohei_cat_happy.png"], "cost": 60},
	{"id": "ch_wuxian", "name": "无限", "tag": "主角 · 大电影1/2", "ability": "御金系 + 空间系（吞噬）", "faction": "妖灵会馆 · 最强人类执行者", "desc": "外表清冷寡言、实力深不可测的人类执行者，实则极其温柔负责。一边教导小黑感知天地灵气，一边默默扛下无数维护平衡的重任。", "quote": "是好是坏，你要自己去看。", "asset": "wuxian_idle.png", "ult_art": "ult_wuxian.png", "glyph": "限", "color": Color(0.376, 0.647, 0.980), "gallery": ["wuxian_idle.png", "wuxian_run.png", "wuxian_cast.png", "wuxian_attack.png", "ult_wuxian.png"], "cost": 100},
	{"id": "ch_luye", "name": "鹿野", "tag": "女主 · 大电影2", "ability": "御金系 · 追毫锁定", "faction": "妖灵会馆 · 无限大弟子", "desc": "冷峻果断、身手利落的年轻执行者，无限的大弟子、小黑的师姐。背负着过往伤痛，在流石会馆遇袭事件中与小黑搭档追查真相。", "quote": "追毫已锁定，无处可逃。", "asset": "luye_idle.png", "ult_art": "ult_luye.png", "glyph": "野", "color": Color(0.220, 0.741, 0.973), "gallery": ["luye_idle.png", "luye_run.png", "luye_cast.png", "luye_guard.png", "luye_kick.png", "ult_luye.png"], "cost": 90},
	{"id": "ch_fengxi", "name": "风息", "tag": "核心 · 大电影1", "ability": "木系 · 豪夺", "faction": "流浪妖精领袖", "desc": "曾经因森林被人类开发而失去家园的木系妖精，执着于向人类夺回属于妖精的家园。性格狠厉却真心爱护同伴，与小黑有着令人唏嘘的羁绊。", "quote": "这是我们的家，谁也别想抢走！", "asset": "", "glyph": "风", "color": Color(0.063, 0.725, 0.506), "cost": 80},
	{"id": "ch_luozhu", "name": "洛竹", "tag": "大电影1", "ability": "木系 · 植物感应与治愈", "faction": "风息小队", "desc": "温柔阳光的木系少年，最先把小黑当作家人一样照顾，总是笑着带小黑找果子、熟悉同伴。", "quote": "欢迎回家，小黑！", "asset": "", "glyph": "竹", "color": Color(0.204, 0.827, 0.600), "cost": 60},
	{"id": "ch_xuhuai", "name": "虚淮", "tag": "大电影1", "ability": "冰系 · 冰封领域", "faction": "风息小队", "desc": "冷静克制的冰系强豪，虽然外表冷漠，却始终默默支持风息与伙伴们，是队伍中最理性的战力。", "quote": "退下，这里交给我。", "asset": "", "glyph": "淮", "color": Color(0.490, 0.827, 0.988), "cost": 70},
	{"id": "ch_tianhu", "name": "天虎", "tag": "大电影1", "ability": "火系 · 烈焰拳", "faction": "风息小队", "desc": "性格直率火爆的大哥，说话大大咧咧，其实心底非常纯粹，非常疼爱洛竹和小黑。", "quote": "别怕，有虎哥在呢！", "asset": "", "glyph": "虎", "color": Color(0.984, 0.573, 0.235), "cost": 70},
	{"id": "ch_nezha", "name": "哪吒", "tag": "大电影1/2", "ability": "火系 · 三昧真火与灵法", "faction": "妖灵会馆 · 传说级战力", "desc": "看似傲娇爱穿潮流卫衣的少年，实则是战力站在顶端的传说级人物，嘴硬心软，多次在关键时刻出手相助。", "quote": "哼，这也要我亲自跑一趟？", "asset": "", "glyph": "哪", "color": Color(0.957, 0.247, 0.369), "cost": 110},
	{"id": "ch_laojun", "name": "老君", "tag": "TV动画 / 蓝溪镇", "ability": "誓约之力 · 深不可测", "faction": "蓝溪镇馆长", "desc": "爱躲在阁楼里追番吃零食的慵懒馆长，其实早已看透世事，默默守护着蓝溪镇与众生之门。", "quote": "来一局游戏吗？", "asset": "", "glyph": "君", "color": Color(0.984, 0.749, 0.141), "cost": 100},
	{"id": "ch_qingning", "name": "清凝", "tag": "蓝溪镇 / TV关联", "ability": "医术与灵气治愈", "faction": "蓝溪镇", "desc": "聪明温柔、勇敢坚韧的医者，总是带着治愈人心的笑容，在战乱与危机中救助无数生灵。", "quote": "只要还有一点希望，就别放弃。", "asset": "", "glyph": "凝", "color": Color(0.976, 0.659, 0.831), "cost": 80},
	{"id": "ch_jiulao", "name": "鸠老 & 池年", "tag": "大电影1/2", "ability": "会馆决策与高阶术法", "faction": "妖灵会馆长老团", "desc": "妖灵会馆中举足轻重的长老与执行高层，在“绝对和平”与“激进防卫”的抉择中推动了大电影2的核心冲突。", "quote": "规则，是为了保护大多数人。", "asset": "", "glyph": "老", "color": Color(0.655, 0.545, 0.980), "cost": 80},
	{"id": "ch_jia", "name": "甲 & 幕后危机", "tag": "大电影2", "ability": "高阶术法与战术布局", "faction": "流石会馆事件关联", "desc": "大电影2中围绕流石会馆失窃事件登场的关键角色，犀利的理念冲突让鹿野与小黑不得不面对更复杂的世界。", "quote": "真正的和平，究竟要付出什么代价？", "asset": "", "glyph": "甲", "color": Color(0.984, 0.443, 0.522), "cost": 90},
	{"id": "ch_xiaobai", "name": "罗小白", "tag": "TV动画女主", "ability": "超强亲和力与行动力", "faction": "人类少女", "desc": "善良乐观、充满活力的人类女孩，在雨夜把流浪的黑猫带回家并取名“罗小黑”，是小黑最温暖的家人。", "quote": "小黑，以后这就是你的家啦！", "asset": "", "glyph": "白", "color": Color(0.992, 0.878, 0.278), "cost": 60},
	{"id": "ch_agen", "name": "阿根", "tag": "TV动画", "ability": "冰系 / 吸收与神秘体质", "faction": "乡下表哥", "desc": "看起来随性慢悠悠的乡下表哥，实际上实力深藏不露、对妖精们格外温柔，带着比丢陪伴小白与小黑度过难忘暑假。", "quote": "慢慢来，不着急。", "asset": "", "glyph": "根", "color": Color(0.404, 0.910, 0.976), "cost": 60},
	{"id": "ch_bidiu", "name": "比丢", "tag": "TV动画团宠", "ability": "吞噬金属与暴走变身", "faction": "乡下萌物", "desc": "圆滚滚软乎乎的小蓝团子，看到金属就两眼放光，平时最粘小黑，但可千万别让它吃到太多铁哦！", "quote": "比丢~比丢~！", "asset": "", "glyph": "丢", "color": Color(0.576, 0.773, 0.992), "cost": 60},
]

const CODEX_BOSSES := [
	{"id": "boss_fox", "name": "迷雾九尾狐", "tag": "幻率之主", "ability": "偷换单位 1 · 折扣陷阱", "faction": "数字王国 / 速度世界", "desc": "栖息在翡翠云山间的狐妖，最擅长用偷换“单位 1”与折扣陷阱迷惑旅人。唯有看清量率对应，方能识破它的九重幻术。", "quote": "你确定，你的单位 1 找对了吗？", "asset": "mon_fox.png", "glyph": "狐", "color": Color(0.753, 0.518, 0.988), "cost": 80},
	{"id": "boss_golem", "name": "玄青机关兽", "tag": "几何守卫", "ability": "立体机关 · 规律锁阵", "faction": "规律森林 / 空间城堡", "desc": "镇守金辉竹林与空间城堡的古老机关，唯有看透长宽高与规律者方能击破。每一道机关都对应一条几何或枚举规律。", "quote": "长、宽、高，缺一不可。", "asset": "mon_golem.png", "glyph": "兽", "color": Color(0.204, 0.827, 0.600), "cost": 100},
	{"id": "boss_dragon", "name": "星渊苍灵龙", "tag": "天穹终极首领", "ability": "逻辑迷雾 · 易错试炼", "faction": "逻辑迷宫 / 易错试炼塔", "desc": "盘踞于极光星渊之巅的苍龙，掌管逻辑迷宫与易错试炼塔的终极考验。它吐出的每一缕雾，都是一道精心设计的易错题。", "quote": "逻辑的尽头，才是真正的星渊。", "asset": "mon_dragon.png", "glyph": "龙", "color": Color(0.220, 0.741, 0.973), "cost": 120},
]

const CODEX_STORIES := [
	{"id": "st_tv1", "series": "TV动画", "chapter": "第 1 篇", "title": "雨夜拾猫 · 初遇罗小白", "summary": "在暴雨倾盆的街角，人类女孩罗小白遇见了偷取天明珠后受伤流浪的小黑猫，把他抱回家擦干、喂饭，取名“罗小黑”，从此结下温暖的羁绊。", "highlight": "暖心起点：学会了信任与被爱的味道。", "glyph": "雨", "color": Color(0.992, 0.878, 0.278), "cost": 50},
	{"id": "st_tv2", "series": "TV动画", "chapter": "第 2 篇", "title": "乡下暑假 · 阿根与比丢", "summary": "小白带着小黑回到乡下外公家过暑假，认识了神秘淡定的表哥阿根和爱吃金属的软萌比丢，也在林间遇见了许多隐藏在人类身边的妖精朋友。", "highlight": "奇趣日常：人类与妖精也能做邻居！", "glyph": "夏", "color": Color(0.290, 0.871, 0.502), "cost": 55},
	{"id": "st_tv3", "series": "TV动画", "chapter": "第 3 篇", "title": "蓝溪镇 · 老君与众生之门", "summary": "追着天明珠的线索，小黑与伙伴们卷入古老的蓝溪镇誓约事件，见识了游戏宅老君与众生之门的神秘规则，也渐渐懂得了“强大”意味着责任。", "highlight": "世界观展开：天地灵气与千年誓约。", "glyph": "镇", "color": Color(0.984, 0.749, 0.141), "cost": 65},
	{"id": "st_tv4", "series": "TV动画", "chapter": "第 4 篇", "title": "成长之路 · 守护与陪伴", "summary": "在一次次小风波与欢笑中，小黑与小白越来越默契，他也用小小的爪子悄悄保护着身边的家人和朋友。", "highlight": "治愈收束：家就是有你在的地方。", "glyph": "家", "color": Color(0.369, 0.918, 0.831), "cost": 60},
	{"id": "st_m1_1", "series": "大电影1", "chapter": "序幕", "title": "森林失落 · 流浪起点", "summary": "大电影1作为TV前传：城市扩张淹没了古老森林，无家可归的小黑独自在霓虹城市里躲藏求生，对人类充满了警惕与不安。", "highlight": "情绪冲突：失去家园的小猫能去向哪里？", "glyph": "林", "color": Color(0.204, 0.827, 0.600), "cost": 60},
	{"id": "st_m1_2", "series": "大电影1", "chapter": "第二幕", "title": "风息相逢 · 温暖的误解", "summary": "风息带着洛竹、虚淮、天虎收留了小黑，给了他久违的陪伴。风息想让人类离开、夺回森林，小黑第一次感受到“同伴”与“立场”的碰撞。", "highlight": "关键转折：风息隐藏着“豪夺”的执念。", "glyph": "逢", "color": Color(0.063, 0.725, 0.506), "cost": 70},
	{"id": "st_m1_3", "series": "大电影1", "chapter": "第三幕", "title": "漂流修行 · 与无限同行", "summary": "执行者无限带着小黑乘木筏跨海前往龙游会馆。从一开始的抵触逃跑，到并肩生火烤鱼、学习感知空间灵气，师徒之情在旅途中悄然生长。", "highlight": "高光成长：学会用自己的眼睛分辨善恶。", "glyph": "修", "color": Color(0.376, 0.647, 0.980), "cost": 80},
	{"id": "st_m1_4", "series": "大电影1", "chapter": "终章", "title": "龙游决战 · 领域初开", "summary": "风息在龙游市发动“豪夺”强行夺取小黑的灵质空间。危急关头，小黑唤醒双灵质空间并肩破局，最终在海边正式拜无限为师，踏上新的旅途。", "highlight": "名场面：师父与小黑的双向奔赴！", "glyph": "域", "color": Color(0.992, 0.878, 0.278), "cost": 95},
	{"id": "st_m2_1", "series": "大电影2", "chapter": "序幕", "title": "流石会馆遇袭 · 危机骤起", "summary": "大电影2中，宁静的修行被突如其来的流石会馆袭击打破，珍贵灵矿若木失窃，各方矛头竟意外指向了最强执行者无限。", "highlight": "悬念爆发：谁能在会馆眼皮下设局？", "glyph": "袭", "color": Color(0.984, 0.443, 0.522), "cost": 75},
	{"id": "st_m2_2", "series": "大电影2", "chapter": "第二幕", "title": "师徒别离 · 鹿野同行", "summary": "为避免局势失控，无限主动留下接受审查。冷静犀利的师姐鹿野奉命带着小黑踏上追踪真凶之路，两人从生疏磨合到彼此托付后背。", "highlight": "新搭档：双弟子联手踏入迷雾！", "glyph": "行", "color": Color(0.220, 0.741, 0.973), "cost": 85},
	{"id": "st_m2_3", "series": "大电影2", "chapter": "第三幕", "title": "追毫寻踪 · 都市暗涌", "summary": "鹿野施展“追毫”银丝在繁华都市与飞行载具间高速追查，一步步揭开伪装与阴谋，小黑也直面了“保护同伴”与“遵守规则”的两难。", "highlight": "视觉巅峰：高燃追毫与立体空间对决！", "glyph": "追", "color": Color(0.655, 0.545, 0.980), "cost": 90},
	{"id": "st_m2_4", "series": "大电影2", "chapter": "终章", "title": "破茧守护 · 和平的重量", "summary": "真相水落石出，无限与两位弟子在绝境中并肩化解危机。经历这次考验，小黑更加成熟，也真正理解了师父与师姐守护这片天地的意义。", "highlight": "燃泪收官：只要并肩，黑夜终会破晓！", "glyph": "晓", "color": Color(0.961, 0.620, 0.043), "cost": 100},
]

const CHECKIN_REWARDS := [
	{"day": 1, "title": "第 1 天", "desc": "金币 ×60", "coins": 60, "gems": 0, "points": 0, "xp_fruits": 0, "hero_shards": 0, "silver_keys": 0, "gold_keys": 0, "gear": ""},
	{"day": 2, "title": "第 2 天", "desc": "灵晶 ×2", "coins": 0, "gems": 2, "points": 0, "xp_fruits": 0, "hero_shards": 0, "silver_keys": 0, "gold_keys": 0, "gear": ""},
	{"day": 3, "title": "第 3 天", "desc": "秘银钥匙 ×1", "coins": 0, "gems": 0, "points": 0, "xp_fruits": 0, "hero_shards": 0, "silver_keys": 1, "gold_keys": 0, "gear": ""},
	{"day": 4, "title": "第 4 天", "desc": "金币 ×80 · 灵果 ×2", "coins": 80, "gems": 0, "points": 0, "xp_fruits": 2, "hero_shards": 0, "silver_keys": 0, "gold_keys": 0, "gear": ""},
	{"day": 5, "title": "第 5 天", "desc": "积分 ×5 · 灵晶 ×2", "coins": 0, "gems": 2, "points": 5, "xp_fruits": 0, "hero_shards": 0, "silver_keys": 0, "gold_keys": 0, "gear": ""},
	{"day": 6, "title": "第 6 天", "desc": "追毫罗盘（史诗法宝）", "coins": 0, "gems": 0, "points": 0, "xp_fruits": 0, "hero_shards": 0, "silver_keys": 0, "gold_keys": 0, "gear": "c_compass"},
	{"day": 7, "title": "第 7 天", "desc": "金币 ×150 · 灵晶 ×10", "coins": 150, "gems": 10, "points": 0, "xp_fruits": 0, "hero_shards": 0, "silver_keys": 0, "gold_keys": 0, "gear": ""},
]

const DAILY_QUESTS := [
	{"id": "dq_answer", "title": "每日修行", "desc": "今日答对 10 道题", "metric": "daily_correct", "target": 10, "reward_coins": 60, "reward_gems": 3},
	{"id": "dq_combo", "title": "连击达人", "desc": "今日最高连击达到 5", "metric": "daily_max_combo", "target": 5, "reward_coins": 50, "reward_gems": 2},
	{"id": "dq_ult", "title": "奥义绽放", "desc": "今日释放 1 次奥义", "metric": "daily_ult_used", "target": 1, "reward_coins": 40, "reward_gems": 2},
	{"id": "dq_heixiu", "title": "嘿咻特训", "desc": "嘿咻战记今日答对 8 题", "metric": "daily_heixiu_correct", "target": 8, "reward_coins": 60, "reward_gems": 3},
]

const CHESTS := {
	"wood": {"name": "木灵箱", "desc": "营地最常见的灵秘宝箱，必得金币与积分。", "asset": "chest_wood.png", "cost_coins": 80, "cost_key": "", "color": Color(0.545, 0.361, 0.235)},
	"silver": {"name": "秘银匣", "desc": "消耗 1 把秘银钥匙，概率开出史诗装备与大量资源。", "asset": "chest_silver.png", "cost_coins": 0, "cost_key": "silver", "color": Color(0.647, 0.729, 0.831)},
	"gold": {"name": "传说金龙箱", "desc": "消耗 1 把金龙钥匙，必得史诗以上装备与丰厚资源。", "asset": "chest_gold.png", "cost_coins": 0, "cost_key": "gold", "color": Color(0.984, 0.749, 0.141)},
}


static func world_color(world: String) -> Color:
	return WORLD_COLORS.get(world, UIKit.TEAL)


static func monster_for_world(world: String) -> Dictionary:
	return MONSTERS[WORLD_MONSTER.get(world, "fox")]


static func hero(key: String) -> Dictionary:
	return HEROES.get(key, HEROES["xiaohei_human"])


static func gear(id: String) -> Dictionary:
	return GEAR.get(id, {})


const CODEX_ART_DIR := "res://assets/images/codex/"


static func codex_art(id: String) -> String:
	## 图鉴立绘自动挂载位：把图片按 <角色id>.png 放进 assets/images/codex/ 即自动生效。
	## 依次尝试 ch_xxx.png / xxx.png，支持 png/webp/jpg/jpeg。
	var names: Array = [id]
	if id.begins_with("ch_"):
		names.append(id.substr(3))
	for n in names:
		for ext in ["png", "webp", "jpg", "jpeg"]:
			var p: String = CODEX_ART_DIR + str(n) + "." + str(ext)
			if ResourceLoader.exists(p):
				return p
	return ""
