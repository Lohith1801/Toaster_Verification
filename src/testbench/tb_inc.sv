//static components
`include "../design/design_inc.sv"
`include "./interface/inf_inc.sv"

//dynamic components
`include "uvm_macros.svh"
import uvm_pkg::*;
`include "./globals/globals_pkg.sv"
import global_pkg::*;
`include "./seq_item.sv"
`include "./reset_seq_item.sv"
`include "./agents/agent_inc.sv"
`include "./env/env_inc.sv"
`include "./sequences/sequences_inc.sv"
`include "./tests/test_inc.sv"