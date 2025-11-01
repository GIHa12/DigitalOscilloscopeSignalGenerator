# 基于FPGA的简易数字示波器和信号发生器

本项目基于野火征途系列FPGA开发板实现的简易数字示波器和信号发生器，具有生成1~12MHz的正弦波、三角波、方波、锯齿波的功能，也具备测量信号频率查看波形的功能。

## 硬件与软件环境

- 野火征途Pro FPGA开发板(CYcloneIV EP4CE10F17C8N)，AD/DA扩展板
- AD/DA芯片：AD9280，AD9708
- 开发工具：Quartus Prime 18.1

## 系统功能框图

待完成



## 核心模块说明

- top_osg_project：顶层模块，实例化各个子模块。

- key_control：独立按键模块，实现波形和频率选择。

- dds：dds信号发生器，可生成1~12MHz的正弦波、三角波、方波、锯齿波。

- tft_ctrl：800x480LCD屏幕驱动，配合lcd_display模块扫描显示信息。

- adc_driver：ADC驱动模块，负责驱动AD9280实现8位模数转换。

- frequency_measure：频率计算模块，根据ADC采样的信息计算频率。

- oscillogra：示波器模块，控制ADC采样，频率计算以及写入波形缓存。

- wavecache：从RAM中将波形数据缓存到这个模块，供LCD读取显示。

- lcd_display：lcd显示模块，驱动tft_ctrl显示信息。

## 待完成的功能

- [ ] 添加可调电阻改变频率的功能
- [ ] 添加示波器中的不同触发模式（上升沿触发，过零点触发）

