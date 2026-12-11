class reset_seq_item extends uvm_sequence_item;
  rand bit          rst_n;
  rand int unsigned cycles;

  constraint c_cycles {
    cycles inside {[1:10]};
  }

  `uvm_object_utils_begin(reset_seq_item)
    `uvm_field_int(rst_n,  UVM_ALL_ON)
    `uvm_field_int(cycles, UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "reset_seq_item");
    super.new(name);
  endfunction
endclass