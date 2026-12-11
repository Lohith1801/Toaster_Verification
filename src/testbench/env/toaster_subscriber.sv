class toaster_subscriber extends uvm_subscriber #(seq_item);
  `uvm_component_utils(toaster_subscriber)

  seq_item tx;

  covergroup toaster_cg;
    
    cp_start   : coverpoint tx.start{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_cancel  : coverpoint tx.cancel{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_bagel   : coverpoint tx.bagel{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_defrost : coverpoint tx.defrost{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_reheat: coverpoint tx.reheat{
      bins low = 1'b0;
      bins high = 1'b1;
    };

    
    cp_level: coverpoint tx.level {
      bins lvl[8] = {[0:7]};
    }

    
    cp_temp_valid: coverpoint tx.temp_valid{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_temp: coverpoint tx.temp iff (tx.temp_valid) {
      bins normal    = {[8'd0:8'd249]};
      bins max_limit  = {8'd250};
      bins over_temp = {[8'd251:8'd255]};
    }

    
    cp_heaters : coverpoint {tx.heater_outer_en, tx.heater_inner_en}  {
      bins both_off        = {2'b00};
      bins inner_on = {2'b01};
      bins both_on    = {2'b11};
      illegal_bins outer_only = {2'b10}; 
    }

    cp_eject       : coverpoint tx.eject{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_busy_led    : coverpoint tx.busy_led{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_bagel_led   : coverpoint tx.bagel_led{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_defrost_led : coverpoint tx.defrost_led{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_err_led     : coverpoint tx.err_led{
      bins low = 1'b0;
      bins high = 1'b1;
    };
    cp_beep        : coverpoint tx.beep{
      bins low = 1'b0;
      bins high = 1'b1;
    };

    //cross
    cx_mode_leds  : cross cp_bagel_led, cp_defrost_led, cp_busy_led;
  endgroup

  function new(string name = "toaster_subscriber", uvm_component parent = null);
    super.new(name, parent);
    toaster_cg = new();
  endfunction

  function void write(seq_item t);
    if (t == null) begin
      `uvm_error(get_type_name(), "Received null seq_item in write()")
      return;
    end
    tx = t;
    toaster_cg.sample();
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(get_type_name(), $sformatf("Functional Coverage: %0.2f%%", toaster_cg.get_coverage()), UVM_LOW)
  endfunction
endclass

`endif