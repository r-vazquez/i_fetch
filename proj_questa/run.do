# Build and run the fetch unit simulation.
# Launch from this directory:   do run.do

if {[file exists work]} { vdel -all }
vlib work

vlog -sv -quiet \
    ../src/i_fetch.sv \
    ../src/tb/i_fetch_tb.sv

vsim -voptargs=+acc work.i_fetch_tb

do wave.do

run -all
