# run_sim.do - ModelSim/Questa simulation script
vlib work
vlog -sv rtl/tlp_encoder.v rtl/tlp_decoder.v rtl/credit_fsm.v \
         rtl/async_fifo.v rtl/power_fsm.v tb/tb_pcie_tlp_top.sv
vsim -voptargs="+acc" tb_pcie_tlp_top
add wave /tb_pcie_tlp_top/*
run -all
wave zoom full