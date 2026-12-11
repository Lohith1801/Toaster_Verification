class toaster_sequencer extends uvm_sequencer #(seq_item);
  `uvm_component_utils(toaster_sequencer)

  function new(string name = "toaster_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass