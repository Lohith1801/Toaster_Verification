class base_sequence extends uvm_sequence #(seq_item);
    `uvm_object_utils(base_sequence)

    function new(string name = "base_sequence");
        super.new(name);
    endfunction
endclass

class base_reset_sequence extends uvm_sequence #(reset_seq_item);
    `uvm_object_utils(base_reset_sequence)

    function new(string name = "base_reset_sequence");
        super.new(name);
    endfunction
endclass 

