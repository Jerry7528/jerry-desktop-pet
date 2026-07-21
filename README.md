# Codex 杰瑞桌宠

一个无需安装额外依赖的 Windows 桌宠。它会置顶陪伴、轻微呼吸摇摆、用眼睛跟随鼠标，也可以沿桌面底部闲逛和自动随机表演。

## 启动

双击 `start-jerry.bat`。首次启动后，杰瑞会出现在桌面右下角，系统托盘也会出现一个备用入口。

## 操作

- 拖动杰瑞：移动位置
- 鼠标滚轮：调整大小
- 双击杰瑞：随机互动并表演动作
- 右键杰瑞：打开功能菜单
- 托盘图标双击：把杰瑞叫回右下角

右键的“动作表演”菜单包含：双手捧帽鞠躬、左手持帽谢幕礼、挥手、成功庆祝、原地连跳、左右摇摆舞、帽檐致意和快速抖动。可以关闭自动随机表演。

“调整大小”菜单提供 72%、100%、118% 和 135% 四档尺寸，鼠标滚轮仍可连续微调。

其他菜单包含：复制问题给 Codex、打开 Codex 网页、编程提示、25 分钟专注、5 分钟休息、桌面闲逛、置顶切换和退出。

## 文件

- `JerryCodexPet.ps1`：桌宠主程序
- `strings.zh-CN.json`：中文文案
- `assets/jerry-codex.png`：透明角色素材
- `assets/jerry-codex-bow.png`：双手捧帽鞠躬
- `assets/jerry-codex-curtain-bow.png`：左手持帽谢幕礼
- `assets/jerry-codex-wave.png`：挥手动作
- `assets/jerry-codex-celebrate.png`：庆祝动作
- 对应的 `*-chroma.png`：保留的原始抠图源素材

## 自检

如果桌宠没有出现，可以在此目录打开 PowerShell 后运行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File .\JerryCodexPet.ps1 -SelfTest
```

看到 `Result : OK` 说明界面和素材均可正常载入。
