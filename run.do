# ModelSim / Questa:  File > Change Directory to this folder, then type:  do run.do
if {[file exists work]} { vdel -all -lib work }
vlib work
vcom -93 src/traffic_pkg.vhd src/input_sync.vhd src/traffic_fsm.vhd src/traffic_top.vhd sim/traffic_tb.vhd
vsim -voptargs=+acc work.traffic_tb
add wave -divider "Test"
add wave -radix decimal CaseNo
add wave nRst ButtonPin NightPin
add wave -divider "Lamps (Red Yellow Green)"
add wave -expand NorthLamps
add wave -expand WestLamps
add wave WalkLamp WaitLamp
add wave -divider "Inside the FSM"
add wave i_Dut/i_Fsm/State
add wave -radix unsigned i_Dut/i_Fsm/Counter
add wave i_Dut/i_Fsm/PedWaiting
run -all
wave zoom full
