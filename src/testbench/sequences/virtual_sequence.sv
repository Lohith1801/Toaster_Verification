class virtual_sequence extends uvm_sequence #(seq_item);
  `uvm_object_utils(virtual_sequence)

  base_sequence seq;
  base_reset_sequence rseq;

  function new(string name = "virtual_sequence");
    super.new(name);
  endfunction

  `uvm_declare_p_sequencer(toaster_virtual_sequencer)

  task  body();
    fork
      seq.start(p_sequencer.main_seqr);
      rseq.start(p_sequencer.rst_seqr);
    join
  endtask 


endclass 