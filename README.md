# 中国石油大学（华东）数电大作业

**《数字电子技术》综合大作业 · 电子 25 级 · 2026–2027 学年第一学期 · 第 6 组**

## 学号显示与音乐播放

在安陆 **EG4X20BG256** FPGA 上，用一个 **50 MHz** 时钟驱动四位共阳数码管、蜂鸣器与 RGB LED。三个按键选择成员，数码管显示学号后四位，蜂鸣器从头播放该成员的 10 秒循环，RGB 使用该组颜色并随音高调光。

[任务书与引脚](docs/requirements.md) · [设计报告（Word）](docs/学号显示与音乐播放器设计报告.docx) · [仿真与时序证据](docs/evidence/README.md) · [实板固化记录](docs/evidence/hardware/flash-validation-2026-12-22.md) · [下载文件](release/README.md)

![按键、数码管、音频和 RGB 的顶层连接](docs/assets/architecture.png)

## 验收要求与实现

| 任务书要求 | 本项目的实现 | 查阅材料 |
| --- | --- | --- |
| 四位学号显示 | 四位共阳数码管动态扫描，整帧 1 kHz，切位时先消隐再更新段码 | [扫描 RTL](rtl/sevenseg_scan.v) · [引脚表](docs/requirements.md#引脚表) |
| 对应音频，10 s 循环 | 单曲 40 个 250 ms 时隙，每个发声时隙末尾含 20 ms 断音，休止符全程静音 | [播放器](rtl/music_player.v) · [计时与音高](docs/music.md) |
| RGB 颜色与音高联动 | 颜色由组号选通，PWM 占空比随音符编号变化，静音时熄灯 | [RGB PWM](rtl/rgb_pitch.v) · [实物验收表](docs/defense.md#实物验收记录) |
| 三键切换和复位 | 两级同步、10 ms 消抖。稳定按下一次产生一个脉冲，重选当前组也从头播放 | [按键模块](rtl/key_filter.v) · [顶层](rtl/student_music_top.v) |
| 50 MHz 系统时钟 | 各模块共用一条时钟，计数器产生扫描、音频与 PWM 的节拍 | [时序约束](constraints/player.sdc) |

### 板上操作

| 按键 | 管脚 | 显示及动作 | RGB 通道掩码 |
| --- | --- | --- | --- |
| KEY1 | D3 | 0323，默认组，从本组音频开头播放 | 001，P12 |
| KEY2 | E4 | 0302，从本组音频开头播放 | 010，N12 |
| KEY3 | E3 | 0308，从本组音频开头播放 | 011，P12、N12 混色方案 |
| KEY0 | C3 | 低有效复位。释放后回到 0323，并从头播放 | 复位期间熄灭 |

同周期出现多个选曲事件时，优先顺序是 KEY1、KEY2、KEY3。默认采用板端低有效位选 `DIGIT_ACTIVE_LOW=1`，扫描器内部仍采用高有效独热位选。设为 0 可输出任务书描述的高有效物理位选。第三组使用混色是对 M12 通道异常的兼容配置，其灯光效果仍需实物确认。

## 设计要点

- [复位同步](rtl/reset_sync.v)采用异步置位、同步释放。[顶层](rtl/student_music_top.v)在收到一次选曲事件时同时更新组号并重启播放状态。
- [蜂鸣器音调](rtl/tone_generator.v)用半周期计数产生约 50% 占空比的方波。半周期计数近似为 50 MHz ÷ (2 × 目标音高)。
- [RGB 调光](rtl/rgb_pitch.v)使用 8 位 PWM，点亮时隙取 `32 + 8 × note`。例如音符编号 1 和 15 对应 40/256 和 152/256 的点亮占空比。亮度依据音符与播放门控计算。
- [引脚约束](constraints/player.adc)和 [20 ns 时序约束](constraints/player.sdc)随 RTL 一同交付。[TD 构建脚本](project/build.tcl)生成配置文件和时序报告。

## 如何复现

在仓库根目录打开 PowerShell。仿真使用 **Vivado XSim 2018.3**，硬件综合与布局布线使用 **安陆 TD 6.2**。

```powershell
.\tools\run_sim.ps1    # 编译与运行全部测试，输出日志和 VCD
.\tools\run_td.ps1     # 综合、布局布线、时序分析及 bitstream 生成
```

仿真输出在 `build/sim/`，TD 输出在 `build/td/`。安装路径不同、想单独运行测试或要复查工具开关，见 [工具说明](docs/toolchain.md)。板上下载和回读使用同版的 [BIT](release/student_music_top.bit) 与 [BMK](release/student_music_top.bmk)，其 SHA-256 见 [下载文件说明](release/README.md)。

## 验证记录

| 阶段 | 已有证据 |
| --- | --- |
| RTL 仿真 | 5 项自检通过，覆盖乐谱循环、50 MHz 默认参数边界、15 个音高、外设与顶层联动 |
| 布局布线 | 447 LUT、174 个寄存器、455 LE。50 MHz 下建立余量 +7.216 ns、保持余量 +0.202 ns，时序违例端点 0 |
| SPI Flash | 2026-12-22，写入、独立校验和重载均有通过日志。重载后立即检查 DONE 失败，随后独立状态检查通过 |
| 断电启动 | 用户确认断电再上电后自动显示 0323 |
| 功能实测 | 数码管显示正常已有用户反馈。三键和复位逐项验收、音高与循环时长、RGB 混色仍待完整实测 |

仿真用缩放参数覆盖长流程，默认 50 MHz 的边界和音调另有测试。原始日志、时序报告、VCD 与参数说明见 [验证记录](docs/evidence/README.md)。后续 Flash 记录见 [实板固化证据](docs/evidence/hardware/flash-validation-2026-12-22.md)，答辩操作顺序见 [答辩与验收](docs/defense.md)。
