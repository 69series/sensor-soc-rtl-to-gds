# Low-Power Sensor Processing SoC

![PDK](https://img.shields.io/badge/PDK-SkyWater%20130nm-blue) ![Flow](https://img.shields.io/badge/Flow-RTL--to--GDS-brightgreen) ![Tool](https://img.shields.io/badge/Tool-OpenROAD-orange) ![RTL](https://img.shields.io/badge/RTL-Verilog-blue) ![Simulator](https://img.shields.io/badge/Simulator-Vivado%20XSim-red) ![Bus](https://img.shields.io/badge/Bus-APB3-lightgrey) ![License](https://img.shields.io/badge/license-MIT-green)

A complete **RTL-to-GDSII** implementation of a low-power sensor processing SoC, built from scratch in Verilog, verified in Vivado, and taken to a fully routed, DRC-clean physical layout using the open-source OpenROAD flow on the SkyWater 130nm process.

## Motivation

After building several embedded systems on ESP32 (sensor pipelines with DHT11/MQ135/ACS712, IoT dashboards, a smart home controller), I wanted to understand what's actually happening below the microcontroller — how the logic I was writing in C/Arduino code translates into real silicon. This project re-implements the core idea of a sensor-monitoring embedded system — read, filter, threshold, alarm, notify — as dedicated hardware, then carries that hardware all the way to a physical chip layout instead of stopping at a devboard.

## Architecture
~~~
+--------------------------------------------------+
             |   Clock/Reset  |
             +-------+--------+
                     |
+--------------------------------------------------+
|              Sensor Processing SoC               |
|                                                  |
|   +-------------+        +----------------+      |
|   |  APB Bus    |<------>| Register Bank  |      |
|   +-------------+        +----------------+      |
|          |                        |              |
|   +-------------+          (enable, threshold,   |
|   | Sensor IF   |           irq_en/status)       |
|   +-------------+                                |
|          |                                       |
|   +-------------+                                |
|   | Data Filter |  (4-tap moving average)        |
|   +-------------+                                |
|          |                                       |
|   +-------------+       +------------------+     |
|   | Alarm Unit  |------>| Interrupt Ctrl   |     |
|   +-------------+       +------------------+     |
|          |                                       |
|   +-------------+                                |
|   | PWM Control |                                |
|   +-------------+                                |
+--------------------------------------------------+
Outputs: GPIO | PWM | Interrupt | Debug status via APB
~~~

Seven RTL modules, connected through an **APB3 register-mapped control interface** — the same class of bus real low-power peripherals use to talk to a host CPU.

| Module | Role |
|---|---|
| `sensor_soc_top` | Top-level integration |
| `sensor_interface` | Latches raw 8-bit sensor input |
| `moving_average_filter` | 4-tap moving average, noise smoothing |
| `alarm_controller` | Threshold comparison on filtered value |
| `interrupt_controller` | Edge-detects alarm, generates IRQ pulse |
| `pwm_controller` | 8-bit PWM output driven by filtered value |
| `register_bank` | APB3 slave: control/status/threshold registers |

## Register Map

| Offset | Name | Access | Description |
|---|---|---|---|
| 0x00 | CTRL | R/W | [0] pipeline enable |
| 0x04 | THRESHOLD | R/W | [7:0] alarm threshold |
| 0x08 | STATUS | RO | [0] alarm, [7:1] raw sensor value |
| 0x0C | FILTERED_VAL | RO | [7:0] filtered sensor reading |
| 0x10 | IRQ_EN | R/W | [0] interrupt enable |
| 0x14 | IRQ_STATUS | R/W1C | [0] interrupt pending (write 1 to clear) |

## Verification

Self-checking directed testbench (`sim/tb_sensor_soc.v`) driving the design over a modeled 2-phase APB3 handshake. Simulated in Vivado XSim.

| # | Check | Result |
|---|---|---|
| 1 | CTRL enable readback | PASS |
| 2 | THRESHOLD readback | PASS |
| 3 | No alarm on low sensor reading | PASS |
| 4 | No IRQ on low sensor reading | PASS |
| 5 | Alarm asserted on high sensor reading | PASS |
| 6 | IRQ asserted after alarm event | PASS |
| 7 | STATUS register reflects alarm bit | PASS |
| 8 | IRQ_STATUS set after event | PASS |
| 9 | IRQ_STATUS cleared after write-1-to-clear | PASS |
| 10 | Alarm deasserted after reading drops | PASS |

![Simulation Waveform](docs/images/sim_waveform.png)
*APB writes, sensor stimulus, and alarm/IRQ response captured in Vivado XSim.*

## Physical Design Flow (RTL → GDS)

Implemented with [OpenROAD-flow-scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts) targeting the **SkyWater 130nm high-density (sky130hd)** open PDK.
RTL (Verilog) → Yosys synthesis → Floorplan → Placement → CTS → Routing → GDSII

| Stage | Tool | Status |
|---|---|---|
| Synthesis | Yosys | 443 cells, 0 errors |
| Floorplan | OpenROAD | 120×120µm core, PDN generated |
| Placement | OpenROAD | 0 overlaps, 0 legalization violations |
| Clock Tree Synthesis | OpenROAD | 9 buffers, 3-level tree, 0 timing violations |
| Routing | OpenROAD (TritonRoute) | **0 DRC violations, 0 antenna violations** |
| GDSII Generation | KLayout | `layout/sensor_soc_top.gds` |

### Key Metrics

| Metric | Value |
|---|---|
| Process | SkyWater 130nm (sky130hd) |
| Clock frequency | 100 MHz (10ns period) |
| Die area | 140 × 140 µm |
| Core area | 120 × 120 µm |
| Final cell count | 2060 (incl. 1393 fill, 180 tap, 63 sequential) |
| Utilization | 33% |
| Total wire length | 8462 µm |
| Vias | 2977 |
| Worst-case IR drop | 76.956 µV (~0.00004% of supply) |
| Setup/hold violations | 0 |
| DRC violations | 0 |

## Layout

![Full Chip](docs/images/layout_final_all.png)
*Complete implemented chip — placement, routing, and clock tree overlaid.*

![Placement](docs/images/layout_placement.png)
*Post-placement cell distribution — timing-driven clustering of connected logic.*

![Routing](docs/images/layout_routing.png)
*Detailed routing across 5 metal layers, 0 DRC violations.*

### Clock Tree

![Clock Tree Diagram](docs/images/clock_tree_diagram.png)
*Clock distribution topology — single root, 3-level buffer tree, 63 sink flip-flops.*

![Clock Tree Layout](docs/images/clock_tree_layout.png)
*Clock tree implemented on the physical die.*

### Signoff Analysis

![Congestion Heatmap](docs/images/congestion_heatmap.png)
*Routing congestion — concentrated near the logic cluster center, no routing failures.*

![IR Drop Heatmap](docs/images/ir_drop_heatmap.png)
*Power grid IR drop — worst case ~77µV, negligible relative to supply voltage.*

## Repository Structure
~~~
Sensor_SoC_ASIC/
├── rtl/            Verilog source (7 modules)
├── sim/             Testbench
├── constraints/      SDC timing constraints
├── synthesis/        Synthesis config + Yosys stats
├── layout/            Final GDSII
├── reports/          Stage-by-stage OpenROAD reports
└── docs/images/       Layout, clock tree and simulation visuals
~~~

## Reproducing This Flow

**Simulation (Vivado):**
~~~
Open sensor_soc_top.v + testbench in Vivado, run Behavioral Simulation
~~~

**RTL-to-GDS (OpenROAD-flow-scripts):**
```bash
cd OpenROAD-flow-scripts/flow
make DESIGN_CONFIG=./designs/sky130hd/sensor_soc/config.mk
```

## Tools Used

- **Design entry / simulation:** Xilinx Vivado 2024.2 (XSim)
- **Logic synthesis:** Yosys
- **Place & route, timing, power:** OpenROAD
- **GDSII generation / viewing:** KLayout
- **PDK:** SkyWater 130nm (sky130hd), via OpenROAD-flow-scripts

## Acknowledgments

Physical design methodology learned at the 5-day workshop **"VLSI Design Using Open-Source Tools"**, organized by NIT Manipur in collaboration with Novel Integrated Electronics (NINE) Labs, IIT Guwahati, in association with MeitY, Government of India.

## License

MIT
