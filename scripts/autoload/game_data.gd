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

const MONSTER_ORDER := [
	"fox", "abacus_monkey", "bamboo_scroll_imp", "gate_spirit_blob", "abacus_jade", "scroll_gilded", "gate_flame_imp", "fox_violet", "abacus_elder",
	"gale_swallow", "windfire_hound", "gate_thunder_puppet", "swallow_storm", "hound_frost", "thunder_overlord",
	"bamboo_mantis", "lantern_moth", "gate_vine_stalker",
	"spatial_owl", "armillary_lion", "golem",
	"bagua_fox", "luban_golem", "gate_frost_wisp", "gate_armored_drone", "bagua_shadow", "luban_obsidian", "frost_crystal", "drone_sentinel", "dragon",
	"ink_bell_fiend", "cinnabar_ape", "bell_crimson",
]

const STAGE_MONSTERS := {
	# 数字王国 (9)
	"KP01-A": "fox",
	"KP01-B": "abacus_monkey",
	"KP01-C": "bamboo_scroll_imp",
	"KP02-A": "gate_spirit_blob",
	"KP02-B": "abacus_jade",
	"KP02-C": "scroll_gilded",
	"KP03-A": "gate_flame_imp",
	"KP03-B": "fox_violet",
	"KP03-C": "abacus_elder",
	# 速度世界 (6)
	"KP04-A": "gale_swallow",
	"KP04-B": "windfire_hound",
	"KP04-C": "gate_thunder_puppet",
	"KP05-A": "swallow_storm",
	"KP05-B": "hound_frost",
	"KP05-C": "thunder_overlord",
	# 规律森林 (3)
	"KP10-A": "bamboo_mantis",
	"KP10-B": "lantern_moth",
	"KP10-C": "gate_vine_stalker",
	# 空间城堡 (3)
	"KP08-A": "spatial_owl",
	"KP08-B": "armillary_lion",
	"KP08-C": "golem",
	# 逻辑迷宫 (9)
	"KP06-A": "bagua_fox",
	"KP06-B": "luban_golem",
	"KP06-C": "gate_frost_wisp",
	"KP07-A": "gate_armored_drone",
	"KP07-B": "bagua_shadow",
	"KP07-C": "luban_obsidian",
	"KP09-A": "frost_crystal",
	"KP09-B": "drone_sentinel",
	"KP09-C": "dragon",
	# 易错试炼塔 (3)
	"ET01-A": "ink_bell_fiend",
	"ET01-B": "cinnabar_ape",
	"ET01-C": "bell_crimson",
}

const MONSTERS := {
	# ===== 原生 10 帧动画首领 (3) =====
	"fox": {
		"id": "fox", "codex_id": "boss_fox", "world": "数字王国",
		"idle_sheet": "anim/mon_fox_idle_anim.png", "idle_frames": 10,
		"name": "迷雾九尾狐", "title": "幻率之主", "element": "幻雾 · 惑心",
		"desc": "栖息在翡翠云山间的狐妖，最擅长用偷换“单位 1”与折扣陷阱迷惑旅人。",
		"quote": "你确定，你的单位 1 找对了吗？",
		"asset": "mon_fox.png", "ult_art": "ult_bg_giant.jpg",
		"glow": Color(0.753, 0.518, 0.988), "aura_color": Color(0.753, 0.518, 0.988),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.0, "hp_mult": 1.0, "fx_style": "fox", "cost": 80,
	},
	"golem": {
		"id": "golem", "codex_id": "boss_golem", "world": "空间城堡",
		"idle_sheet": "anim/mon_golem_idle_anim.png", "idle_frames": 10,
		"name": "玄青机关兽", "title": "几何守卫", "element": "玄铁 · 立体",
		"desc": "镇守金辉竹林与空间城堡的古老机关，唯有看透长宽高与规律者方能击破。",
		"quote": "长、宽、高，缺一不可。",
		"asset": "mon_golem.png", "ult_art": "ult_bg_xiaohei.jpg",
		"glow": Color(0.204, 0.827, 0.600), "aura_color": Color(0.204, 0.827, 0.600),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.0, "hp_mult": 1.08, "fx_style": "golem", "cost": 100,
	},
	"dragon": {
		"id": "dragon", "codex_id": "boss_dragon", "world": "逻辑迷宫",
		"idle_sheet": "anim/mon_dragon_idle_anim.png", "idle_frames": 10,
		"name": "星渊苍灵龙", "title": "天穹终极首领", "element": "星渊 · 逻辑",
		"desc": "盘踞于极光星渊之巅的苍龙，掌管逻辑迷宫与易错试炼塔的终极考验。",
		"quote": "逻辑的尽头，才是真正的星渊。",
		"asset": "mon_dragon.png", "ult_art": "ult_bg_wuxian.jpg",
		"glow": Color(0.220, 0.741, 0.973), "aura_color": Color(0.220, 0.741, 0.973),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.05, "hp_mult": 1.15, "fx_style": "dragon", "cost": 120,
	},

	# ===== 12 张全新国风专属怪物 PNG =====
	"abacus_monkey": {
		"id": "abacus_monkey", "codex_id": "boss_abacus_monkey", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "算珠灵猴", "title": "数算淘灵", "element": "玉算 · 巧思",
		"desc": "抱持翠玉算盘跃行山涧的灵猴，拨动珠子便能将小数与百分数打乱重排。",
		"quote": "咔哒咔哒，少算一珠可不行！",
		"asset": "monsters/abacus_monkey.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.404, 0.902, 0.784), "aura_color": Color(0.404, 0.902, 0.784),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.02, "hp_mult": 1.0, "fx_style": "projectile", "cost": 70,
	},
	"bamboo_scroll_imp": {
		"id": "bamboo_scroll_imp", "codex_id": "boss_bamboo_scroll_imp", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "墨简书灵", "title": "典籍司算", "element": "墨简 · 灵文",
		"desc": "由古算竹简吸收灵气化形的书灵，最爱考较分数化简与比值转化。",
		"quote": "字里行间皆有数理，读仔细了！",
		"asset": "monsters/bamboo_scroll_imp.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.984, 0.749, 0.341), "aura_color": Color(0.984, 0.749, 0.341),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.02, "hp_mult": 1.04, "fx_style": "rune", "cost": 75,
	},
	"gale_swallow": {
		"id": "gale_swallow", "codex_id": "boss_gale_swallow", "world": "速度世界",
		"idle_sheet": "", "idle_frames": 1,
		"name": "疾风青燕", "title": "追风信使", "element": "疾风 · 行程",
		"desc": "穿梭于翡翠云崖间的青燕，翼展掠起气流，专考相遇与追及时间。",
		"quote": "追得上我的尾风，才算过关！",
		"asset": "monsters/gale_swallow.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.320, 0.851, 0.960), "aura_color": Color(0.320, 0.851, 0.960),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.02, "hp_mult": 1.0, "fx_style": "slash", "cost": 75,
	},
	"windfire_hound": {
		"id": "windfire_hound", "codex_id": "boss_windfire_hound", "world": "速度世界",
		"idle_sheet": "", "idle_frames": 1,
		"name": "风火疾犬", "title": "踏焰巡使", "element": "风火 · 奔袭",
		"desc": "四足燃着青金风火的妖犬，擅长折返跑与变速路程陷阱。",
		"quote": "呼——先算清每段路的速度！",
		"asset": "monsters/windfire_hound.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.984, 0.569, 0.282), "aura_color": Color(0.984, 0.569, 0.282),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.04, "hp_mult": 1.05, "fx_style": "claw", "cost": 80,
	},
	"bamboo_mantis": {
		"id": "bamboo_mantis", "codex_id": "boss_bamboo_mantis", "world": "规律森林",
		"idle_sheet": "", "idle_frames": 1,
		"name": "竹影螳螂", "title": "翠刃棋手", "element": "木灵 · 周期",
		"desc": "潜伏在金辉竹海中的翠刃灵妖，双镰挥出有节奏的数列剑阵。",
		"quote": "三斩一歇，你看出下一招了吗？",
		"asset": "monsters/bamboo_mantis.png", "ult_art": "bg_arena_bamboo.jpg",
		"glow": Color(0.290, 0.871, 0.502), "aura_color": Color(0.290, 0.871, 0.502),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.04, "hp_mult": 1.02, "fx_style": "slash", "cost": 80,
	},
	"lantern_moth": {
		"id": "lantern_moth", "codex_id": "boss_lantern_moth", "world": "规律森林",
		"idle_sheet": "", "idle_frames": 1,
		"name": "纹翼灯蛾", "title": "光影编纹", "element": "萤火 · 搭配",
		"desc": "羽翼上浮现发光对称纹路的夜蛾，振翅间洒出组合与枚举光阵。",
		"quote": "不重不漏，灯纹才会为你点亮。",
		"asset": "monsters/lantern_moth.png", "ult_art": "bg_arena_bamboo.jpg",
		"glow": Color(0.992, 0.840, 0.420), "aura_color": Color(0.992, 0.840, 0.420),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.02, "hp_mult": 1.04, "fx_style": "rune", "cost": 80,
	},
	"spatial_owl": {
		"id": "spatial_owl", "codex_id": "boss_spatial_owl", "world": "空间城堡",
		"idle_sheet": "", "idle_frames": 1,
		"name": "折空夜枭", "title": "维度巡夜", "element": "折空 · 视图",
		"desc": "双翼能折叠几何平面的夜枭，守在空间城堡高窗，考察三视图与展开图。",
		"quote": "换个角度，体积也会开口说话。",
		"asset": "monsters/spatial_owl.png", "ult_art": "bg_arena_bamboo.jpg",
		"glow": Color(0.655, 0.545, 0.980), "aura_color": Color(0.655, 0.545, 0.980),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.04, "hp_mult": 1.04, "fx_style": "portal", "cost": 85,
	},
	"armillary_lion": {
		"id": "armillary_lion", "codex_id": "boss_armillary_lion", "world": "空间城堡",
		"idle_sheet": "", "idle_frames": 1,
		"name": "浑仪石狮", "title": "镇星石卫", "element": "浑仪 · 柱体",
		"desc": "背负古铜浑天仪环的石狮，吼声激荡球面与圆柱体积波纹。",
		"quote": "底面积乘以高，稳如星轨！",
		"asset": "monsters/armillary_lion.png", "ult_art": "bg_arena_bamboo.jpg",
		"glow": Color(0.840, 0.720, 0.420), "aura_color": Color(0.840, 0.720, 0.420),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.06, "hp_mult": 1.08, "fx_style": "impact", "cost": 90,
	},
	"bagua_fox": {
		"id": "bagua_fox", "codex_id": "boss_bagua_fox", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "奇门玄狐", "title": "八卦谋士", "element": "奇门 · 推理",
		"desc": "踏着八卦步游走迷宫的玄狐，最擅长设下真假话与条件假设谜题。",
		"quote": "若是全假设为真，破绽自现！",
		"asset": "monsters/bagua_fox.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.753, 0.545, 0.988), "aura_color": Color(0.753, 0.545, 0.988),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.04, "hp_mult": 1.05, "fx_style": "tether", "cost": 85,
	},
	"luban_golem": {
		"id": "luban_golem", "codex_id": "boss_luban_golem", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "机关鲁班匣", "title": "榫卯巧匠", "element": "榫卯 · 盈亏",
		"desc": "由百枚玄木榫卯拼合的灵匣傀儡，每解开一道盈亏谜题便露出一格锁芯。",
		"quote": "多退少补，差额自有解法。",
		"asset": "monsters/luban_golem.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.957, 0.749, 0.341), "aura_color": Color(0.957, 0.749, 0.341),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.06, "hp_mult": 1.08, "fx_style": "impact", "cost": 90,
	},
	"ink_bell_fiend": {
		"id": "ink_bell_fiend", "codex_id": "boss_ink_bell_fiend", "world": "易错试炼塔",
		"idle_sheet": "", "idle_frames": 1,
		"name": "镇魂墨钟妖", "title": "警世钟鸣", "element": "玄音 · 审题",
		"desc": "悬于试炼塔檐下的古墨铜钟妖，专敲碎粗心旅人的单位与审题防线。",
		"quote": "铛——看清是周长还是面积！",
		"asset": "monsters/ink_bell_fiend.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.420, 0.860, 0.780), "aura_color": Color(0.420, 0.860, 0.780),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.05, "hp_mult": 1.1, "fx_style": "impact", "cost": 95,
	},
	"cinnabar_ape": {
		"id": "cinnabar_ape", "codex_id": "boss_cinnabar_ape", "world": "易错试炼塔",
		"idle_sheet": "", "idle_frames": 1,
		"name": "朱砂墨魈", "title": "批注狂猿", "element": "朱砂 · 纠偏",
		"desc": "身染朱砂印泥的塔中墨魈，手里握着红笔专门勾出错题破绽。",
		"quote": "这里漏了加一！重算！",
		"asset": "monsters/cinnabar_ape.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.984, 0.443, 0.522), "aura_color": Color(0.984, 0.443, 0.522),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.06, "hp_mult": 1.12, "fx_style": "claw", "cost": 100,
	},

	# ===== 6 张众生之门妖灵立绘复用 =====
	"gate_spirit_blob": {
		"id": "gate_spirit_blob", "codex_id": "boss_gate_spirit_blob", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "黑化灵质团", "title": "混沌灵沫", "element": "灵质 · 聚合",
		"desc": "游离在数字裂隙中的灵质聚合体，喜欢把分子分母揉成一团迷惑双眼。",
		"quote": "咕噜……别把我们算混啦。",
		"asset": "gate/enemy_spirit_blob.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.540, 0.860, 0.780), "aura_color": Color(0.540, 0.860, 0.780),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 0.96, "hp_mult": 0.98, "fx_style": "dust", "cost": 65,
	},
	"gate_flame_imp": {
		"id": "gate_flame_imp", "codex_id": "boss_gate_flame_imp", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "烈焰炎妖", "title": "赤火算童", "element": "烈焰 · 比例",
		"desc": "跳动着赤金火苗的调皮小妖，火光越旺，折扣计算越容易眼花。",
		"quote": "嘿嘿，折上折可不是直接相加！",
		"asset": "gate/enemy_flame_imp.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.984, 0.569, 0.235), "aura_color": Color(0.984, 0.569, 0.235),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 0.98, "hp_mult": 1.02, "fx_style": "projectile", "cost": 70,
	},
	"gate_frost_wisp": {
		"id": "gate_frost_wisp", "codex_id": "boss_gate_frost_wisp", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "霜晶浮灵", "title": "寒思幽火", "element": "寒冰 · 推理",
		"desc": "悬浮在冰雾回廊间的霜晶灵体，冷静精准，吐出冻住思路的逻辑冰锥。",
		"quote": "冷静下来，先排除不可能。",
		"asset": "gate/enemy_frost_wisp.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.490, 0.827, 0.988), "aura_color": Color(0.490, 0.827, 0.988),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.0, "hp_mult": 1.04, "fx_style": "beam", "cost": 75,
	},
	"gate_vine_stalker": {
		"id": "gate_vine_stalker", "codex_id": "boss_gate_vine_stalker", "world": "规律森林",
		"idle_sheet": "", "idle_frames": 1,
		"name": "藤影木妖", "title": "青藤缠阵", "element": "木藤 · 递推",
		"desc": "以古藤为躯的林中妖灵，藤蔓每节都藏着前两项之和的秘密。",
		"quote": "顺着藤结往下摸，规律就在其中。",
		"asset": "gate/enemy_vine_stalker.png", "ult_art": "bg_arena_bamboo.jpg",
		"glow": Color(0.204, 0.827, 0.560), "aura_color": Color(0.204, 0.827, 0.560),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.02, "hp_mult": 1.06, "fx_style": "tether", "cost": 80,
	},
	"gate_thunder_puppet": {
		"id": "gate_thunder_puppet", "codex_id": "boss_gate_thunder_puppet", "world": "速度世界",
		"idle_sheet": "", "idle_frames": 1,
		"name": "雷符机关傀", "title": "电掣傀儡", "element": "雷符 · 工程",
		"desc": "以雷霆符箓驱动的机关造物，双臂转速飞快，擅长考较工程合作效率。",
		"quote": "两队合力，效率相加别忘了倒数！",
		"asset": "gate/enemy_thunder_puppet.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.992, 0.858, 0.278), "aura_color": Color(0.992, 0.858, 0.278),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.04, "hp_mult": 1.08, "fx_style": "beam", "cost": 85,
	},
	"gate_armored_drone": {
		"id": "gate_armored_drone", "codex_id": "boss_gate_armored_drone", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "灵装重傀", "title": "铁甲枢机", "element": "灵铁 · 守阵",
		"desc": "重甲披挂的巡逻灵傀，正面玄盾厚重，唯有抓准逻辑破绽方能击穿。",
		"quote": "核心运算中……防线无懈可击！",
		"asset": "gate/enemy_armored_drone.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.620, 0.780, 0.960), "aura_color": Color(0.620, 0.780, 0.960),
		"tint": Color(1.0, 1.0, 1.0, 1.0), "scale_mult": 1.04, "hp_mult": 1.08, "fx_style": "impact", "cost": 85,
	},

	# ===== 12 种高阶妖化 / 古灵变体（色温 + 缩放 + 光环 + 独立名号） =====
	"abacus_jade": {
		"id": "abacus_jade", "codex_id": "boss_abacus_jade", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "翡翠算猿", "title": "碧珠妙手", "element": "碧玉 · 量率",
		"desc": "炼化碧玉灵珠后的高阶算猴，拨珠速度倍增，专设多步量率对应题。",
		"quote": "碧珠生光，单位 1 别找岔啦！",
		"asset": "monsters/abacus_monkey.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.204, 0.960, 0.680), "aura_color": Color(0.204, 0.960, 0.680),
		"tint": Color(0.76, 1.06, 0.88, 1.0), "scale_mult": 1.06, "hp_mult": 1.06, "fx_style": "projectile", "cost": 80,
	},
	"scroll_gilded": {
		"id": "scroll_gilded", "codex_id": "boss_scroll_gilded", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "金册墨灵", "title": "金章守卷", "element": "金墨 · 比例",
		"desc": "镀上御金古纹的墨简典灵，展开金色卷轴考验连比与按比分配。",
		"quote": "金卷启封，总量先拆几份？",
		"asset": "monsters/bamboo_scroll_imp.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(1.0, 0.820, 0.320), "aura_color": Color(1.0, 0.820, 0.320),
		"tint": Color(1.12, 0.96, 0.72, 1.0), "scale_mult": 1.08, "hp_mult": 1.08, "fx_style": "rune", "cost": 85,
	},
	"fox_violet": {
		"id": "fox_violet", "codex_id": "boss_fox_violet", "world": "数字王国",
		"idle_sheet": "anim/mon_fox_idle_anim.png", "idle_frames": 10,
		"name": "紫雾妖狐", "title": "幽岚幻主", "element": "幽岚 · 折扣",
		"desc": "沐浴紫岚灵雾的九尾幻狐，擅用利润率与浓度变化迷惑挑战者。",
		"quote": "这缕紫雾里，藏着真实的原价。",
		"asset": "mon_fox.png", "ult_art": "ult_bg_giant.jpg",
		"glow": Color(0.880, 0.440, 0.980), "aura_color": Color(0.880, 0.440, 0.980),
		"tint": Color(0.96, 0.78, 1.12, 1.0), "scale_mult": 1.05, "hp_mult": 1.1, "fx_style": "fox", "cost": 90,
	},
	"abacus_elder": {
		"id": "abacus_elder", "codex_id": "boss_abacus_elder", "world": "数字王国",
		"idle_sheet": "", "idle_frames": 1,
		"name": "玄算猴王", "title": "数字界镇守", "element": "赤金 · 总算",
		"desc": "数字王国深处的大算师，赤金算珠化作漫天流星考验综合数感。",
		"quote": "接住这记连环算珠雨吧！",
		"asset": "monsters/abacus_monkey.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(1.0, 0.620, 0.340), "aura_color": Color(1.0, 0.620, 0.340),
		"tint": Color(1.12, 0.84, 0.76, 1.0), "scale_mult": 1.12, "hp_mult": 1.12, "fx_style": "impact", "cost": 95,
	},
	"swallow_storm": {
		"id": "swallow_storm", "codex_id": "boss_swallow_storm", "world": "速度世界",
		"idle_sheet": "", "idle_frames": 1,
		"name": "雷羽青燕", "title": "破空疾影", "element": "雷风 · 流水",
		"desc": "翅羽闪烁电弧的疾风青燕，在顺流逆流间考验相对速度。",
		"quote": "顺风借力，逆风稳心！",
		"asset": "monsters/gale_swallow.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.320, 0.940, 1.0), "aura_color": Color(0.320, 0.940, 1.0),
		"tint": Color(0.76, 0.96, 1.15, 1.0), "scale_mult": 1.06, "hp_mult": 1.06, "fx_style": "beam", "cost": 85,
	},
	"hound_frost": {
		"id": "hound_frost", "codex_id": "boss_hound_frost", "world": "速度世界",
		"idle_sheet": "", "idle_frames": 1,
		"name": "凛风追犬", "title": "霜蹄猎手", "element": "霜风 · 过桥",
		"desc": "踏着寒霜奔袭的异色风火犬，专门把火车过桥与车身长度藏入题干。",
		"quote": "别忘了算上我自己的身长！",
		"asset": "monsters/windfire_hound.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(0.560, 0.840, 1.0), "aura_color": Color(0.560, 0.840, 1.0),
		"tint": Color(0.78, 0.92, 1.14, 1.0), "scale_mult": 1.08, "hp_mult": 1.08, "fx_style": "claw", "cost": 90,
	},
	"thunder_overlord": {
		"id": "thunder_overlord", "codex_id": "boss_thunder_overlord", "world": "速度世界",
		"idle_sheet": "", "idle_frames": 1,
		"name": "狂雷傀帅", "title": "速度界镇守", "element": "紫金 · 雷掣",
		"desc": "雷符机关的统帅形态，浑身金紫雷环轰鸣，统领速度世界终极试炼。",
		"quote": "雷动千钧，唯快与准能破之！",
		"asset": "gate/enemy_thunder_puppet.png", "ult_art": "bg_arena_jade.jpg",
		"glow": Color(1.0, 0.720, 0.280), "aura_color": Color(1.0, 0.720, 0.280),
		"tint": Color(1.14, 0.90, 0.74, 1.0), "scale_mult": 1.12, "hp_mult": 1.12, "fx_style": "beam", "cost": 100,
	},
	"bagua_shadow": {
		"id": "bagua_shadow", "codex_id": "boss_bagua_shadow", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "幽门影狐", "title": "暗卦迷踪", "element": "暗紫 · 排除",
		"desc": "遁入奇门阴影中的玄狐分身，双目幽紫，设下层层排除与逆推机关。",
		"quote": "正路走不通时，试着倒推看看。",
		"asset": "monsters/bagua_fox.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.760, 0.420, 0.980), "aura_color": Color(0.760, 0.420, 0.980),
		"tint": Color(0.84, 0.74, 1.14, 1.0), "scale_mult": 1.08, "hp_mult": 1.08, "fx_style": "portal", "cost": 95,
	},
	"luban_obsidian": {
		"id": "luban_obsidian", "codex_id": "boss_luban_obsidian", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "玄铜鲁班尊", "title": "古铜巧尊", "element": "玄铜 · 统筹",
		"desc": "淬炼玄铜之躯的鲁班巨匣，讲究时间统筹与最优分配方案。",
		"quote": "同时开工，才能最短时间破局！",
		"asset": "monsters/luban_golem.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(1.0, 0.680, 0.260), "aura_color": Color(1.0, 0.680, 0.260),
		"tint": Color(1.12, 0.86, 0.68, 1.0), "scale_mult": 1.10, "hp_mult": 1.12, "fx_style": "impact", "cost": 100,
	},
	"frost_crystal": {
		"id": "frost_crystal", "codex_id": "boss_frost_crystal", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "绯晶寒灵", "title": "镜花冰魄", "element": "绯晶 · 抽屉",
		"desc": "折射绯红霞光的霜晶灵体，考验最不利原则与抽屉思维。",
		"quote": "想保证成功，先算最坏情况！",
		"asset": "gate/enemy_frost_wisp.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(1.0, 0.569, 0.720), "aura_color": Color(1.0, 0.569, 0.720),
		"tint": Color(1.14, 0.80, 0.94, 1.0), "scale_mult": 1.06, "hp_mult": 1.08, "fx_style": "tether", "cost": 90,
	},
	"drone_sentinel": {
		"id": "drone_sentinel", "codex_id": "boss_drone_sentinel", "world": "逻辑迷宫",
		"idle_sheet": "", "idle_frames": 1,
		"name": "巡界天枢傀", "title": "青芒哨卫", "element": "青芒 · 均分",
		"desc": "换装青芒核心的高阶灵装重傀，精准计算平均数与移多补少。",
		"quote": "移多补少，方得天枢平衡。",
		"asset": "gate/enemy_armored_drone.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(0.320, 0.960, 0.880), "aura_color": Color(0.320, 0.960, 0.880),
		"tint": Color(0.76, 1.08, 1.08, 1.0), "scale_mult": 1.10, "hp_mult": 1.12, "fx_style": "beam", "cost": 95,
	},
	"bell_crimson": {
		"id": "bell_crimson", "codex_id": "boss_bell_crimson", "world": "易错试炼塔",
		"idle_sheet": "", "idle_frames": 1,
		"name": "劫火镇魂钟", "title": "试炼塔终极守", "element": "劫火 · 终审",
		"desc": "塔顶绽放赤金劫火的镇魂巨钟，融合全系列易错陷阱，是终极审题大考。",
		"quote": "最后一鸣，愿你不再落入老陷阱！",
		"asset": "monsters/ink_bell_fiend.png", "ult_art": "bg_arena_sky.jpg",
		"glow": Color(1.0, 0.420, 0.420), "aura_color": Color(1.0, 0.420, 0.420),
		"tint": Color(1.16, 0.78, 0.74, 1.0), "scale_mult": 1.14, "hp_mult": 1.18, "fx_style": "impact", "cost": 120,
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
	var key: String = str(WORLD_MONSTER.get(world, "fox"))
	return MONSTERS.get(key, MONSTERS["fox"])


static func monster_key_for_stage(stage_id: String, world: String = "数字王国") -> String:
	if STAGE_MONSTERS.has(stage_id):
		return str(STAGE_MONSTERS[stage_id])
	return str(WORLD_MONSTER.get(world, "fox"))


static func monster_for_stage(stage_id: String, world: String = "数字王国") -> Dictionary:
	var key: String = monster_key_for_stage(stage_id, world)
	return MONSTERS.get(key, MONSTERS["fox"])


static func monster_key_for_rush(step_idx: int) -> String:
	if MONSTER_ORDER.is_empty():
		return "fox"
	var idx: int = absi(step_idx) % MONSTER_ORDER.size()
	return str(MONSTER_ORDER[idx])


static func all_codex_bosses() -> Array:
	var out: Array = []
	for key in MONSTER_ORDER:
		var k: String = String(key)
		if not MONSTERS.has(k):
			continue
		var m: Dictionary = MONSTERS[k]
		var name_str: String = str(m.get("name", k))
		var g_char: String = name_str.substr(name_str.length() - 1, 1) if name_str.length() > 0 else "妖"
		out.append({
			"id": str(m.get("codex_id", "boss_" + k)),
			"monster_key": k,
			"name": name_str,
			"tag": str(m.get("title", "妖灵")),
			"ability": str(m.get("element", "灵气 · 试炼")),
			"faction": str(m.get("world", "数字王国")),
			"desc": str(m.get("desc", "")),
			"quote": str(m.get("quote", "")),
			"asset": str(m.get("asset", "")),
			"glyph": g_char,
			"color": m.get("glow", UIKit.TEAL),
			"tint": m.get("tint", Color(1, 1, 1, 1)),
			"scale_mult": float(m.get("scale_mult", 1.0)),
			"cost": int(m.get("cost", 80)),
		})
	return out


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
