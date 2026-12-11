`include "./toaster_sequencer.sv"
`include "./toaster_driver.sv"
`include "./toaster_monitor.sv"


class toaster_agent extends uvm_agent;
  `uvm_component_utils(toaster_agent)

  toaster_sequencer seqr;
  toaster_driver    drv;
  toaster_monitor   mon;

  function new(string name = "toaster_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon = toaster_monitor::type_id::create("mon", this);
    seqr = toaster_sequencer::type_id::create("seqr", this);
    drv  = toaster_driver::type_id::create("drv", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    drv.seq_item_port.connect(seqr.seq_item_export);
  endfunction
endclass