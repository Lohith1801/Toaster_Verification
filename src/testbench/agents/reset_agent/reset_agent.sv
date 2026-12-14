class reset_agent extends uvm_agent;
  `uvm_component_utils(reset_agent)

  reset_sequencer                   r_seqr;
  reset_driver                      r_drv;
  reset_monitor                     r_mon;

  function new(string name = "reset_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    r_mon = reset_monitor::type_id::create("r_mon", this);
    if (get_is_active() == UVM_ACTIVE) begin
      r_seqr = reset_sequencer::type_id::create("r_seqr", this);
      r_drv  = reset_driver::type_id::create("r_drv", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    r_drv.seq_item_port.connect(r_seqr.seq_item_export);
  endfunction
endclass



