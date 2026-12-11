`ifndef START_BAGEL_SEQ_SV
`define START_BAGEL_SEQ_SV

class start_bagel_seq extends uvm_sequence #(seq_item);
  `uvm_object_utils(start_bagel_seq)

  rand bit [2:0] toast_level;
  int unsigned   toast_cycles;

  constraint c_level_range {
    toast_level inside {[3'd1 : 3'd7]};
  }

  function new(string name = "start_bagel_seq");
    super.new(name);
  endfunction

  task body();
    seq_item tx;

    if (!this.randomize()) begin
      `uvm_fatal(get_type_name(), "Failed to randomize toast_level in start_bagel_seq")
    end

    toast_cycles = int'(toast_level) * `T_UNIT;

    
    repeat (`initial_rst_n) begin
      tx = seq_item::type_id::create("tx");
      start_item(tx);
      assert(tx.randomize() with {
        rst_n      == 1'b0;
        start      == 1'b0;
        cancel     == 1'b0;
        bagel      == 1'b0;
        defrost    == 1'b0;
        reheat     == 1'b0;
        temp_valid == 1'b0;
      });
      finish_item(tx);
    end

    
    tx = seq_item::type_id::create("tx");
    start_item(tx);
    assert(tx.randomize() with {
      rst_n      == 1'b1;
      start      == 1'b0;
      cancel     == 1'b0;
      bagel      == 1'b0;
      defrost    == 1'b0;
      reheat     == 1'b0;
      level      == toast_level;
      temp_valid == 1'b0;
    });
    finish_item(tx);

    // 3. Rising edge on bagel to select bagel mode
    tx = seq_item::type_id::create("tx");
    start_item(tx);
    assert(tx.randomize() with {
      rst_n      == 1'b1;
      start      == 1'b0;
      cancel     == 1'b0;
      bagel      == 1'b1;
      defrost    == 1'b0;
      reheat     == 1'b0;
      level      == toast_level;
      temp_valid == 1'b0;
    });
    finish_item(tx);

    // 4. Release bagel and press start (rising edge on start)
    tx = seq_item::type_id::create("tx");
    start_item(tx);
    assert(tx.randomize() with {
      rst_n      == 1'b1;
      start      == 1'b1;
      cancel     == 1'b0;
      bagel      == 1'b0;
      defrost    == 1'b0;
      reheat     == 1'b0;
      level      == toast_level;
      temp_valid == 1'b0;
    });
    finish_item(tx);

    // 5. Release start and hold for toast_cycles (level * T_UNIT)
    repeat (toast_cycles) begin
      tx = seq_item::type_id::create("tx");
      start_item(tx);
      assert(tx.randomize() with {
        rst_n      == 1'b1;
        start      == 1'b0;
        cancel     == 1'b0;
        bagel      == 1'b0;
        defrost    == 1'b0;
        reheat     == 1'b0;
        temp_valid == 1'b0;
      });
      finish_item(tx);
    end

    // 6. Extra idle/beep drain cycles so eject & beep finish cleanly
    repeat (`BEEP_LEN + 2) begin
      tx = seq_item::type_id::create("tx");
      start_item(tx);
      assert(tx.randomize() with {
        rst_n      == 1'b1;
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

`endif