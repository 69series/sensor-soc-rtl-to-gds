export DESIGN_NAME = sensor_soc_top
export PLATFORM = sky130hd

export VERILOG_FILES = \
    designs/sky130hd/sensor_soc/src/sensor_soc_top.v \
    designs/sky130hd/sensor_soc/src/sensor_interface.v \
    designs/sky130hd/sensor_soc/src/moving_average_filter.v \
    designs/sky130hd/sensor_soc/src/alarm_controller.v \
    designs/sky130hd/sensor_soc/src/interrupt_controller.v \
    designs/sky130hd/sensor_soc/src/pwm_controller.v \
    designs/sky130hd/sensor_soc/src/register_bank.v

export CLOCK_PORT = clk
export CLOCK_PERIOD = 10
export SDC_FILE = designs/sky130hd/sensor_soc/constraint.sdc

# Floorplan
export DIE_AREA = 0 0 140 140
export CORE_AREA = 10 10 130 130

