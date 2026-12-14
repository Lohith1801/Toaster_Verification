class toaster_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(toaster_scoreboard)
  `uvm_analysis_imp_decl(_r_mon_imp)

  uvm_analysis_imp #(seq_item, toaster_scoreboard) mon_imp;
  uvm_analysis_imp_r_mon_imp #(reset_seq_item, toaster_scoreboard) r_mon_imp;

  mode_e mode;
  int    test_id;

  // Expected output values
  bit    exp_heater_outer_en;
  bit    exp_heater_inner_en;
  bit    exp_eject;
  bit    exp_busy_led;
  bit    exp_bagel_led;
  bit    exp_defrost_led;
  bit    exp_err_led;
  bit    exp_beep;

  int unsigned timeout;
  int unsigned beep_rem;
  bit          toast_started;
  bit          error;
  bit          hot_latched;

  // Prev cc buttons
  bit prev_start;
  bit prev_cancel;
  bit prev_bagel;
  bit prev_defrost;
  bit prev_reheat;

  function new(string name = "toaster_scoreboard", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon_imp = new("mon_imp", this);
    r_mon_imp = new("r_mon_imp", this);

    if (!uvm_config_db#(int)::get(this, "", "test_id", test_id)) begin
      `uvm_warning(get_full_name(), "Unable to get test_id!")
    end

    reset2ideal();
  endfunction

  function void write_r_mon_imp(reset_seq_item rtx);
    if (rtx == null) begin
      `uvm_error(get_full_name(), "Received null seq_item!")
      return;
    end
    
    if(rtx.rst_n == 0) begin
      reset2ideal();
      return;
    end
  endfunction

  function int unsigned calc_toast_cycles(bit [2:0] lvl_in);
    int unsigned base_cyc;
    
    base_cyc = int'(lvl_in) * `T_UNIT;

    if (mode == REHEAT)
      return `T_REHEAT;
    else if (mode == DEFROST || mode == BAGEL_DEFROST)
      return base_cyc + (base_cyc / 2);
    else
      return base_cyc;
  endfunction

  function void update_expected_outputs();
    exp_busy_led        = toast_started && !error;
    exp_heater_inner_en = toast_started && !error;
    exp_heater_outer_en = toast_started && !error &&
                          !(mode == BAGEL || mode == BAGEL_DEFROST || mode == BAGEL_REHEAT);

    exp_bagel_led   = (mode == BAGEL || mode == BAGEL_DEFROST || mode == BAGEL_REHEAT);
    exp_defrost_led = (mode == DEFROST || mode == BAGEL_DEFROST);
    exp_err_led     = error;
    exp_beep        = (beep_rem > 0);
  endfunction

  function void compare_outputs(seq_item tx);
    if (tx.heater_outer_en !== exp_heater_outer_en ||
        tx.heater_inner_en !== exp_heater_inner_en ||
        tx.eject           !== exp_eject           ||
        tx.busy_led        !== exp_busy_led        ||
        tx.bagel_led       !== exp_bagel_led       ||
        tx.defrost_led     !== exp_defrost_led     ||
        tx.err_led         !== exp_err_led         ||
        tx.beep            !== exp_beep) begin
      `uvm_error(get_full_name(), $sformatf(
        "Mismatch: EXP {out=%b, in=%b, ej=%b, busy=%b, bg=%b, df=%b, err=%b, bp=%b} | ACT {out=%b, in=%b, ej=%b, busy=%b, bg=%b, df=%b, err=%b, bp=%b}",
        exp_heater_outer_en, exp_heater_inner_en, exp_eject, exp_busy_led,
        exp_bagel_led, exp_defrost_led, exp_err_led, exp_beep,
        tx.heater_outer_en, tx.heater_inner_en, tx.eject, tx.busy_led,
        tx.bagel_led, tx.defrost_led, tx.err_led, tx.beep
      ))
    end
  endfunction

  function void write(seq_item tx);
    bit          start_p, cancel_p, bagel_p, defrost_p, reheat_p;
    int unsigned press_cnt;
    bit          over_temp;

    if (tx == null) begin
      `uvm_error(get_full_name(), "Received null seq_item!")
      return;
    end

    if (tx.rst_n === 1'b0) begin
      reset2ideal();
      return;
    end

    if (is_unknown_outputs(tx)) begin
      `uvm_error(get_full_name(), "X/Z detected on DUT outputs")
      return;
    end

    // Rising-edge presses this cycle
    start_p   = tx.start   && !prev_start;
    cancel_p  = tx.cancel  && !prev_cancel;
    bagel_p   = tx.bagel   && !prev_bagel;
    defrost_p = tx.defrost && !prev_defrost;
    reheat_p  = tx.reheat  && !prev_reheat;
    press_cnt = $countones({start_p, cancel_p, bagel_p, defrost_p, reheat_p});

    if (tx.temp_valid && (tx.temp > `TEMP_LIMIT))
      hot_latched = 1'b1;

    over_temp = hot_latched || (tx.temp_valid && (tx.temp > `TEMP_LIMIT));

    // Default single-cycle pulse / countdown updates
    exp_eject = 1'b0;
    if (beep_rem > 0)
      beep_rem--;

    if (error) begin
      // Latched ERROR state until reset
      error = 1'b1;
    end
    else if (!toast_started) begin
      // IDLE state: ignore simultaneous new presses (> 1)
      if (press_cnt <= 1) begin
        if (start_p) begin
          if (!over_temp) begin
            timeout       = calc_toast_cycles(tx.level);
            toast_started = 1'b1;
          end
        end
        else if (bagel_p) begin
          case (mode)
            NONE:            mode = BAGEL;
            BAGEL:           mode = NONE;
            DEFROST:         mode = BAGEL_DEFROST;
            BAGEL_DEFROST:   mode = DEFROST;
            REHEAT:          mode = BAGEL_REHEAT;
            BAGEL_REHEAT:    mode = REHEAT;
            default:         mode = BAGEL;
          endcase
        end
        else if (defrost_p) begin
          case (mode)
            NONE:            mode = DEFROST;
            DEFROST:         mode = NONE;
            BAGEL:           mode = BAGEL_DEFROST;
            BAGEL_DEFROST:   mode = BAGEL;
            REHEAT,
            BAGEL_REHEAT:    mode = DEFROST; // defrost clears reheat
            default:         mode = DEFROST;
          endcase
        end
        else if (reheat_p) begin
          case (mode)
            NONE:            mode = REHEAT;
            REHEAT:          mode = NONE;
            BAGEL:           mode = BAGEL_REHEAT;
            BAGEL_REHEAT:    mode = BAGEL;
            DEFROST,
            BAGEL_DEFROST:   mode = REHEAT;  // reheat clears defrost
            default:         mode = REHEAT;
          endcase
        end
        else if (cancel_p) begin
          mode = NONE;
        end
      end
    end
    else begin
      // TOAST state: over-temp wins over cancel and timeout
      if (over_temp) begin
        error         = 1'b1;
        toast_started = 1'b0;
        exp_eject     = 1'b1;
        timeout       = 0;
      end
      else if (cancel_p) begin
        toast_started = 1'b0;
        mode          = NONE;
        exp_eject     = 1'b1;
        timeout       = 0;
      end
      else if (timeout <= 0) begin
        toast_started = 1'b0;
        mode          = NONE;
        exp_eject     = 1'b1;
        beep_rem      = `BEEP_LEN;
        timeout       = 0;
      end
      else begin
        timeout--;
      end
    end

    update_expected_outputs();
    compare_outputs(tx);

    // Save button states for next cycle's edge detection
    prev_start   = tx.start;
    prev_cancel  = tx.cancel;
    prev_bagel   = tx.bagel;
    prev_defrost = tx.defrost;
    prev_reheat  = tx.reheat;
  endfunction

  function void reset2ideal();
    mode                = NONE;
    exp_heater_outer_en = 1'b0;
    exp_heater_inner_en = 1'b0;
    exp_eject           = 1'b0;
    exp_busy_led        = 1'b0;
    exp_bagel_led       = 1'b0;
    exp_defrost_led     = 1'b0;
    exp_err_led         = 1'b0;
    exp_beep            = 1'b0;
    timeout             = 0;
    beep_rem            = 0;
    toast_started       = 1'b0;
    error               = 1'b0;
    hot_latched         = 1'b0;
    prev_start          = 1'b0;
    prev_cancel         = 1'b0;
    prev_bagel          = 1'b0;
    prev_defrost        = 1'b0;
    prev_reheat         = 1'b0;
  endfunction

  function bit is_unknown_outputs(seq_item tx);
    return $isunknown({tx.heater_outer_en,tx.heater_inner_en,tx.eject,tx.busy_led,tx.bagel_led,tx.defrost_led,tx.err_led,tx.beep});
  endfunction
endclass