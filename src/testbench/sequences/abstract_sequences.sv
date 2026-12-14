virtual class base_sequence extends uvm_sequence #(seq_item);
    function new(string name = "base_sequence");
        super.new(name);
    endfunction
endclass

virtual class base_reset_sequence extends uvm_sequence #(reset_seq_item);
    function new(string name = "base_reset_sequence");
        super.new(name);
    endfunction
endclass 

