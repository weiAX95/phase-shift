# 相变 · PHASE SHIFT

44 秒，1920 × 1080，60 fps。配乐为 120 BPM，48 kHz 立体声。

## 重建成片

在装有 Xcode Command Line Tools 和 Node.js 22 的 Apple 芯片 Mac 上，解压后进入本目录，运行以下命令。

```bash
bash remake.sh
```

首次运行会在工程内安装锁定的 npm 依赖，Remotion 会下载渲染所需的浏览器。请预留网络和约 3 GB 磁盘空间。各段原始画面由 Metal 逐帧生成，压缩包未重复保存视频中间文件。生成的成片为当前目录下的 Phase-Shift.mp4。再次运行会重用未修改的分段，片尾字标和最终编码会重新执行。

重建完毕后运行 `npm start` 可以用 Remotion Studio 查看时间线。修改 `src/Root.tsx` 的时间线后，用 `npm run render -- edited.mp4` 导出整个新版本。快速重建脚本的拼接顺序和时间由 `encode.sh` 及 `render-plates.sh` 决定。

## 镜头与文件

| 时间 | 场景 | 源文件 |
| --- | --- | --- |
| 00–10 秒 | 液态金属从海面升起，液滴环绕 | shaders/core.metal |
| 10–20 秒 | 恒星与九层机械环 | shaders/portal.metal |
| 20–28 秒 | 穿越光隧道 | shaders/tunnel.metal |
| 28–38 秒 | 行星、山脉和日出 | shaders/coast.metal |
| 38–44 秒 | 日冕与中英文矢量字标 | shaders/end.metal 和 src/Title.tsx |

`engine.m` 负责调度 Metal 渲染及多重采样。`shaders/post.metal` 处理泛光、色调映射与颗粒。修改镜头后可先生成单帧检查效果，例如 `./bin/film portal 12.5 1280 checks/portal.png 6 1 .66 60`。第二个参数使用全片时间，单位为秒。

## 原创配乐

可直接使用 `public/score.wav`，文件包含配乐、混响和同步音效。音频合成源码为 `score.py`。如需重新制作声音，在工程根目录下用 Python 3.12 的独立环境运行下列命令。最后一条命令会重写配乐文件。

```bash
python3.12 -m venv .venv
.venv/bin/python -m pip install -r music-requirements.txt
(cd public && ../.venv/bin/python ../score.py)
```
