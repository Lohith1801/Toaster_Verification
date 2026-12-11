class toaster_virtual_sequencer extends uvm_sequencer #(uvm_sequence_item);
  `uvm_component_utils(toaster_virtual_sequencer)

  toaster_sequencer main_seqr;
  reset_sequencer   rst_seqr;

  function new(string name = "toaster_virtual_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass