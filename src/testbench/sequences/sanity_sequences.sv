
class start_bagel_seq extends base_sequence;
  `uvm_object_utils(start_bagel_seq)

  int toast_cycles =  3* `T_UNIT;

  function new(string name = "start_bagel_seq");
    super.new(name);
  endfunction

  task body();
    seq_item tx;

    //ideal values
    tx = seq_item::type_id::create("tx");
    start_item(tx);
    assert(tx.randomize() with {
      start      == 1'b0;
      cancel     == 1'b0;
      bagel      == 1'b0;
      defrost    == 1'b0;
      reheat     == 1'b0;
      level      == 3'd0;
      temp_valid == 1'b0;
    });
    finish_item(tx);

    //mode select, level select
    tx = seq_item::type_id::create("tx");
    start_item(tx);
    assert(tx.randomize() with {
      start      == 1'b0;
      cancel     == 1'b0;
      bagel      == 1'b1;
      defrost    == 1'b0;
      reheat     == 1'b0;
      level      == 3'd3;
      temp_valid == 1'b0;
    });
    finish_item(tx);

    //start lever on
    tx = seq_item::type_id::create("tx");
    start_item(tx);
    assert(tx.randomize() with {
      start      == 1'b1;
      cancel     == 1'b0;
      bagel      == 1'b1;
      defrost    == 1'b0;
      reheat     == 1'b0;
      level      == 3'd3;
      temp_valid == 1'b0;
    });
    finish_item(tx);

    //after start 
    repeat (toast_cycles) begin
      tx = seq_item::type_id::create("tx");
      start_item(tx);
      assert(tx.randomize() with {
        start      == 1'b0;
        cancel     == 1'b0;
        bagel      == 1'b0;
        defrost    == 1'b0;
        reheat     == 1'b0;
        temp_valid == 1'b0;
      });
      finish_item(tx);
    end

    //after timeout
    repeat (`BEEP_LEN + 2) begin
      tx = seq_item::type_id::create("tx");
      start_item(tx);
      assert(tx.randomize() with {
        start      == 1'b0;
        cancel     == 1'b0;
        bagel      == 1'b0;
        defrost    == 1'b0;
        reheat     == 1'b0;
        temp_valid == 1'b0;
      });
      finish_item(tx);
    end
  endtask
endclass

class mid_reset_sequence extends base_reset_sequence;

  `uvm_object_utils(mid_reset_sequence)

  int toast_cycles = 3*`T_UNIT;

  function new(string name = "mid_reset_sequence");
    super.new(name);
  endfunction 

  reset_seq_item rtx;

  task body();
    for(int i=0;i<(3+toast_cycles+`BEEP_LEN+2);i++) begin
      rtx = reset_seq_item::type_id::create("rtx");
      if(i >=6 && i<=10) begin
        start_item(rtx);
        if(!rtx.randomize() with {reset_state == ASSERT;}) begin
          `uvm_error(get_full_name(),"could not randomize !")
        end
        finish_item(rtx);
      end
      else begin
        start_item(rtx);
        if(!rtx.randomize() with {reset_state == DEASSERT;}) begin
          `uvm_error(get_full_name(),"could not randomize !")
        end
        finish_item(rtx);
      end

    end
  endtask 

endclass

  class no_reset_sequence extends base_reset_sequence;

  `uvm_object_utils(no_reset_sequence)

  int toast_cycles = 3*`T_UNIT;

  function new(string name = "no_reset_sequence");
    super.new(name);
  endfunction 

  reset_seq_item rtx;

  task body();
    for(int i=0;i<(3+toast_cycles+`BEEP_LEN+2);i++) begin
      rtx = reset_seq_item::type_id::create("rtx");
    
        start_item(rtx);
        if(!rtx.randomize() with {reset_state == DEASSERT;}) begin
          `uvm_error(get_full_name(),"could not randomize !")
        end
        finish_item(rtx);
      end
  endtask 

endclass 
 
