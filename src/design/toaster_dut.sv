// ============================================================================= 

// toaster_ctrl : Toaster controller RTL 

// ----------------------------------------------------------------------------- 

// STATES 

//   IDLE  : waiting. Mode buttons select options, start begins toasting. 

//   TOAST : heating. Only cancel is accepted; all other buttons are ignored. 

//   ERROR : over-temperature. Heaters off, err_led latched. Exit only by reset. 

// 

// BUTTONS 

//   - Each button is a synchronous, active-high level. A press is detected on 

//     its rising edge, so holding a button counts as ONE press, and a button 

//     still held when the state changes does not fire again. 

//   - NO PRIORITY: if two or more buttons have a new press in the same cycle 

//     while IDLE, the whole press is ignored (no button wins). 

//   - After start, every button except cancel is ignored until toasting ends. 

// 

// MODE SELECTION (IDLE only, each press toggles the option) 

//   - bagel   : toggles bagel mode   -> only the inner heater is used 

//   - defrost : toggles defrost mode -> toast time + 50%  (clears reheat) 

//   - reheat  : toggles reheat mode  -> fixed T_REHEAT    (clears defrost) 

//   - cancel  : clears all selected modes 

//   - bagel can be combined with defrost or with reheat. 

//   - defrost and reheat are mutually exclusive, so the time is never ambiguous. 

//   - All selections clear when a toast ends (done or cancel). 

// 

// LEVEL AND TIME 

//   - level[2:0] is captured when start is pressed; changing it mid-toast has 

//     no effect. level = 0 is treated as 1 (spec range is 1-7). 

//   - normal  : time = level * T_UNIT 

//   - defrost : time = level * T_UNIT + floor(level * T_UNIT / 2) 

//   - reheat  : time = T_REHEAT (level ignored) 

//   - The heaters are on for exactly 'time' cycles. 

// 

// TEMPERATURE 

//   - The last valid sample is held, since the ADC updates only every N cycles. 

//   - TOAST -> ERROR when the current or held sample is > TEMP_LIMIT. 

//     The heaters turn off on the next clock edge (within the 2-cycle limit). 

//   - Over-temperature wins over cancel and over time-out in the same cycle. 

//   - start is refused (stays IDLE, no error) if the toaster is already hot, 

//     so the heaters never switch on above the limit. 

// ============================================================================= 

module toaster_ctrl #( 

  parameter int T_UNIT     = 100,   // cycles per toast level        (>= 1) 

  parameter int T_REHEAT   = 150,   // fixed reheat time in cycles   (>= 1) 

  parameter int TEMP_LIMIT = 250,   // trip when temp > TEMP_LIMIT   (0..254) 

  parameter int BEEP_LEN   = 4      // beep duration in cycles       (>= 1) 

) ( 

  input  logic       clk, 

  input  logic       rst_n, 

 

  // Button panel 

  input  logic       start, 

  input  logic       cancel, 

  input  logic       bagel, 

  input  logic       defrost, 

  input  logic       reheat, 

  input  logic [2:0] level, 

 

  // Temperature sensor 

  input  logic [7:0] temp, 

  input  logic       temp_valid, 

 

  // Heater control 

  output logic       heater_outer_en, 

  output logic       heater_inner_en, 

 

  // Eject / display 

  output logic       eject, 

  output logic       busy_led, 

  output logic       bagel_led, 

  output logic       defrost_led, 

  output logic       err_led, 

  output logic       beep 

); 

 

  // --------------------------------------------------------------------------- 

  // Sizing 

  // --------------------------------------------------------------------------- 

  localparam int MAX_TOAST = 7 * T_UNIT + (7 * T_UNIT) / 2;            // level 7 + defrost 

  localparam int MAX_TIME  = (MAX_TOAST > T_REHEAT) ? MAX_TOAST : T_REHEAT; 

  localparam int TW        = $clog2(MAX_TIME + 1); 

  localparam int BW        = (BEEP_LEN > 1) ? $clog2(BEEP_LEN + 1) : 1; 

 

  typedef enum logic [1:0] {IDLE = 2'd0, TOAST = 2'd1, ERROR = 2'd2} state_e; 

  state_e state; 

 

  // --------------------------------------------------------------------------- 

  // Rising-edge press detection 

  // Bit order: {start, cancel, bagel, defrost, reheat} 

  // --------------------------------------------------------------------------- 

  logic [4:0] btn, btn_q, press; 

 

  assign btn   = {start, cancel, bagel, defrost, reheat}; 

  assign press = btn & ~btn_q; 

 

  always_ff @(posedge clk or negedge rst_n) 

    if (!rst_n) btn_q <= '0; 

    else        btn_q <= btn;           // updated in every state 

 

  logic start_p, cancel_p, bagel_p, defrost_p, reheat_p; 

  assign {start_p, cancel_p, bagel_p, defrost_p, reheat_p} = press; 

 

  // More than one new press in the same cycle -> no priority, ignore all 

  logic multi_press; 

  assign multi_press = (press & (press - 5'd1)) != 5'd0; 

 

  // --------------------------------------------------------------------------- 

  // Temperature: hold the last valid sample 

  // --------------------------------------------------------------------------- 

  logic hot_q;          // last valid sample was over the limit 

  logic hot_now;        // sample arriving this cycle is over the limit 

  logic over_temp; 

 

  assign hot_now   = temp_valid && (temp > 8'(TEMP_LIMIT)); 

  assign over_temp = hot_now || hot_q; 

 

  always_ff @(posedge clk or negedge rst_n) 

    if (!rst_n)          hot_q <= 1'b0; 

    else if (temp_valid) hot_q <= hot_now; 

 

  // --------------------------------------------------------------------------- 

  // Toast time (computed from the level present when start is pressed) 

  // --------------------------------------------------------------------------- 

  logic          bagel_sel, defrost_sel, reheat_sel; 

  logic [2:0]    lvl; 

  logic [TW-1:0] base_time, toast_time; 

 

  assign lvl        = (level == 3'd0) ? 3'd1 : level; 

  assign base_time  = TW'(lvl) * TW'(T_UNIT); 

  assign toast_time = reheat_sel  ? TW'(T_REHEAT)                : 

                      defrost_sel ? base_time + (base_time >> 1) : 

                                    base_time; 

 

  // --------------------------------------------------------------------------- 

  // Main FSM 

  // --------------------------------------------------------------------------- 

  logic [TW-1:0] timer; 

  logic [BW-1:0] beep_cnt; 

 

  always_ff @(posedge clk or negedge rst_n) begin 

    if (!rst_n) begin 

      state       <= IDLE; 

      timer       <= '0; 

      bagel_sel   <= 1'b0; 

      defrost_sel <= 1'b0; 

      reheat_sel  <= 1'b0; 

      eject       <= 1'b0; 

      err_led     <= 1'b0; 

      beep_cnt    <= '0; 

    end 

    else begin 

      eject <= 1'b0;                                    // 1-cycle pulse by default 

      if (beep_cnt != '0) beep_cnt <= beep_cnt - 1'b1; 

 

      case (state) 

        // ---------------------------------------------------------------- IDLE 

        IDLE: begin 

          if (!multi_press) begin 

            if (start_p) begin 

              if (!over_temp) begin                     // refuse to heat when hot 

                timer <= toast_time; 

                state <= TOAST; 

              end 

            end 

            else if (bagel_p) begin 

              bagel_sel <= ~bagel_sel; 

            end 

            else if (defrost_p) begin 

              defrost_sel <= ~defrost_sel; 

              reheat_sel  <= 1'b0;                      // defrost and reheat exclusive 

            end 

            else if (reheat_p) begin 

              reheat_sel  <= ~reheat_sel; 

              defrost_sel <= 1'b0; 

            end 

            else if (cancel_p) begin 

              {bagel_sel, defrost_sel, reheat_sel} <= 3'b000; 

            end 

          end 

        end 

 

        // --------------------------------------------------------------- TOAST 

        // Only cancel is looked at, so other buttons cannot mask it. 

        TOAST: begin 

          if (over_temp) begin                          // highest priority: safety 

            state   <= ERROR; 

            eject   <= 1'b1; 

            err_led <= 1'b1; 

          end 

          else if (cancel_p) begin 

            state <= IDLE; 

            eject <= 1'b1; 

            {bagel_sel, defrost_sel, reheat_sel} <= 3'b000; 

          end 

          else if (timer <= TW'(1)) begin               // toast finished 

            state    <= IDLE; 

            eject    <= 1'b1; 

            beep_cnt <= BW'(BEEP_LEN); 

            {bagel_sel, defrost_sel, reheat_sel} <= 3'b000; 

          end 

          else begin 

            timer <= timer - 1'b1; 

          end 

        end 

 

        // --------------------------------------------------------------- ERROR 

        // Stays here until reset; all buttons ignored. 

        ERROR: ; 

 

        default: state <= IDLE;                         // recover from illegal state 

      endcase 

    end 

  end 

 

  // --------------------------------------------------------------------------- 

  // Outputs (decoded from registered state -> change only on clock edges) 

  // --------------------------------------------------------------------------- 

  assign heater_inner_en = (state == TOAST); 

  assign heater_outer_en = (state == TOAST) && !bagel_sel; 

  assign busy_led        = (state == TOAST); 

  assign bagel_led       = bagel_sel; 

  assign defrost_led     = defrost_sel; 

  assign beep            = (beep_cnt != '0); 

 

endmodule 