interface toaster_interface (input logic clk);
  logic       rst_n;
  logic       start;
  logic       cancel;
  logic       bagel;
  logic       defrost;
  logic       reheat;
  logic [2:0] level;

  logic [7:0] temp;
  logic       temp_valid;

  logic       heater_outer_en;
  logic       heater_inner_en;

  logic       eject;
  logic       busy_led;
  logic       bagel_led;
  logic       defrost_led;
  logic       err_led;
  logic       beep;

  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output start, cancel, bagel, defrost, reheat, level;
    output temp, temp_valid;
  endclocking

  clocking mon_cb @(posedge clk);
    default input #1step output #1;
    input start, cancel, bagel, defrost, reheat, level, rst_n;
    input temp, temp_valid;
    input heater_outer_en, heater_inner_en;
    input eject, busy_led, bagel_led, defrost_led, err_led, beep;
  endclocking

endinterface