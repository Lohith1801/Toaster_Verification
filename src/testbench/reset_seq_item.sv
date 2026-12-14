class reset_seq_item extends uvm_sequence_item;
  rand bit          rst_n;
  rand reset_state_e reset_state;

  constraint c1{
    solve reset_state before rst_n;
  }

  constraint c2{
    if(reset_state == ASSERT){
      rst_n == 0;
    }
    else{
      rst_n == 1;
    }
  }

  `uvm_object_utils_begin(reset_seq_item)
    `uvm_field_int(rst_n,  UVM_ALL_ON)
    `uvm_field_enum(reset_state_e, reset_state, UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "reset_seq_item");
    super.new(name);
  endfunction
endclass