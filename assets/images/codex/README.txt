# 图鉴立绘挂载目录

把角色立绘按 **角色 id** 命名放进本目录，游戏会自动读取，无需改代码：

```
assets/images/codex/ch_fengxi.png     ← 风息
assets/images/codex/ch_luozhu.png     ← 洛竹
assets/images/codex/ch_xuhuai.png     ← 虚淮
assets/images/codex/ch_tianhu.png     ← 天虎
assets/images/codex/ch_nezha.png      ← 哪吒
assets/images/codex/ch_laojun.png     ← 老君
assets/images/codex/ch_qingning.png   ← 清凝
assets/images/codex/ch_jiulao.png     ← 鸠老 & 池年
assets/images/codex/ch_jia.png        ← 甲 & 幕后危机
assets/images/codex/ch_xiaobai.png    ← 罗小白
assets/images/codex/ch_agen.png       ← 阿根
assets/images/codex/ch_bidiu.png      ← 比丢
```

- 支持 png / webp / jpg / jpeg，建议竖构图、透明背景、高度 ≥ 512px。
- 也接受去掉 `ch_` 前缀的短名（如 `fengxi.png`）。
- 放好后需要重新导入一次资源（编辑器里打开工程，或 `godot --headless --path . --import`）。
- 已有的 4 位主角（小黑 / 无限 / 鹿野）不受影响，仍使用包内立绘与奥义图。
