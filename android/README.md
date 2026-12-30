# 签名密钥说明

本仓库**不包含**任何签名密钥（`.keystore` 已通过 `.gitignore` 排除）。

重新导出 APK 前，请生成自己的密钥，并在 `export_presets.cfg`（或 Godot 编辑器的导出预设界面）中填写：

- release：`keystore/release`、`keystore/release_user`、`keystore/release_password`
- debug：可在 Godot 编辑器设置 `export/android/debug_keystore` 配置默认调试密钥库

示例（Windows PowerShell）：

```powershell
keytool -genkeypair -v -keystore android/release.keystore -alias mathadventure `
  -keyalg RSA -keysize 2048 -validity 10000 -storepass <你的密码> -keypass <你的密码> `
  -dname "CN=Math Adventure Camp, OU=GameDev, O=MathCamp, L=Shanghai, S=Shanghai, C=CN"
```

`export_presets.cfg` 中的密钥字段默认已清空。
