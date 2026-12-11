`include "./globals/globals_pkg.sv"
import global_pkg::*;
`include "../design/design_inc.sv"
`include "./tb_inc.sv"

module tb_top;
  
  import tb_pkg::*;

  bit clk;

  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  toaster_interface toaster_inf (.clk(clk));

  toaster_ctrl dut #(.T_UNIT(`T_UNIT), .T_REHEAT(`T_REHEAT), .TEMP_LIMIT(`TEMP_LIMIT), .BEEP_LEN(`BEEP_LEN))
  (.clk(vif.clk), .rst_n(vif.rst_n), .start(vif.start), .cancel(vif.cancel), 
  .bagel(vif.bagel), .defrost(vif.defrost), .reheat(vif.reheat), .level(vif.level),
  .temp(vif.temp), .temp_valid(vif.temp_valid),.heater_outer_en(vif.heater_outer_en), 
  .heater_inner_en(vif.heater_inner_en), .eject(vif.eject), .busy_led(vif.busy_led), 
  .bagel_led(vif.bagel_led), .defrost_led(vif.defrost_led), .err_led(vif.err_led), .beep(vif.beep));

  initial begin
    uvm_config_db#(virtual toaster_interface)::set(null, "*", "vif", toaster_inf);
    run_test();
  end

  initial begin
        toaster_inf.rst_n = 1'b0;
        #20;
        toaster_inf.rst_n = 1'b1;
    end
endmodule
