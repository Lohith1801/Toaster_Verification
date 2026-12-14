`include "./tb_inc.sv"

module tb_top;

  bit clk;

  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  //interface
  toaster_interface toaster_inf (.clk(clk));

  //dut
  toaster_ctrl #(.T_UNIT(`T_UNIT), .T_REHEAT(`T_REHEAT), .TEMP_LIMIT(`TEMP_LIMIT), .BEEP_LEN(`BEEP_LEN)) dut
  (.clk(toaster_inf.clk), .rst_n(toaster_inf.rst_n), .start(toaster_inf.start), .cancel(toaster_inf.cancel), 
  .bagel(toaster_inf.bagel), .defrost(toaster_inf.defrost), .reheat(toaster_inf.reheat), .level(toaster_inf.level),
  .temp(toaster_inf.temp), .temp_valid(toaster_inf.temp_valid),.heater_outer_en(toaster_inf.heater_outer_en), 
  .heater_inner_en(toaster_inf.heater_inner_en), .eject(toaster_inf.eject), .busy_led(toaster_inf.busy_led), 
  .bagel_led(toaster_inf.bagel_led), .defrost_led(toaster_inf.defrost_led), .err_led(toaster_inf.err_led), .beep(toaster_inf.beep));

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
