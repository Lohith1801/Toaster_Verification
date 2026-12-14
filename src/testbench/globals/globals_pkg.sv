  `define T_UNIT 100
  `define T_REHEAT 150
  `define TEMP_LIMIT 250
  `define BEEP_LEN 4
  `define initial_rst_n 5
package global_pkg;
  typedef enum int {NONE,BAGEL,DEFROST,REHEAT,BAGEL_DEFROST,BAGEL_REHEAT} mode_e;
  typedef enum bit {ASSERT, DEASSERT} reset_state_e;
endpackage