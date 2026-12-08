# Wave setup for the fetch unit.

onerror {resume}
quietly WaveActivateNextPane {} 0

set TB /i_fetch_tb
set Q  $TB/DUT

add wave -noupdate -divider {Clock / Reset}
add wave -noupdate $TB/clk
add wave -noupdate $TB/rst_n

add wave -noupdate -divider {Cache request}
add wave -noupdate -radix hexadecimal $Q/pc_in
add wave -noupdate $Q/cache_rd_en
add wave -noupdate $Q/abort
add wave -noupdate -radix hexadecimal $Q/dout
add wave -noupdate $Q/dout_valid
add wave -noupdate $Q/pending
add wave -noupdate -radix hexadecimal $Q/fetch_pc
add wave -noupdate -radix hexadecimal $Q/req_pc

add wave -noupdate -divider {Dispatch}
add wave -noupdate $Q/rd_en
add wave -noupdate $Q/empty
add wave -noupdate -radix hexadecimal $Q/pc_out
add wave -noupdate -radix hexadecimal $Q/inst
add wave -noupdate -radix hexadecimal $TB/exp_pc

add wave -noupdate -divider {Pointers}
add wave -noupdate -radix unsigned $Q/wp
add wave -noupdate -radix unsigned $Q/rp
add wave -noupdate -radix unsigned -label {wp line} {/i_fetch_tb/DUT/wp[4:2]}
add wave -noupdate -radix unsigned -label {rp line} {/i_fetch_tb/DUT/rp[4:2]}
add wave -noupdate -radix unsigned -label {rp inside line} {/i_fetch_tb/DUT/rp[1:0]}
add wave -noupdate -radix unsigned $Q/occupied
add wave -noupdate $Q/fifo_empty
add wave -noupdate $Q/fifo_full

add wave -noupdate -divider {Branch and bypass}
add wave -noupdate $Q/jmp_branch_valid
add wave -noupdate -radix hexadecimal $Q/jmp_branch_address
add wave -noupdate -radix hexadecimal $Q/jump_line
add wave -noupdate $Q/bypass
add wave -noupdate $Q/line_write
add wave -noupdate $Q/do_read

add wave -noupdate -divider {Queue contents}
add wave -noupdate -radix hexadecimal $Q/fifo
add wave -noupdate -radix hexadecimal $Q/fifo_pc

add wave -noupdate -divider {Scoreboard}
add wave -noupdate -radix unsigned $TB/checks
add wave -noupdate -radix unsigned $TB/errors
add wave -noupdate -radix unsigned $TB/lost

configure wave -namecolwidth 200
configure wave -valuecolwidth 130
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ns} {600 ns}
