`include "./toaster_scoreboard.sv"
`include "./toaster_subscriber.sv"
`include "./toaster_virtual_sequencer.sv"

class toaster_env extends uvm_env;
  `uvm_component_utils(toaster_env)

  toaster_agent agt;
  reset_agent r_agnt;
  toaster_scoreboard scb;
  toaster_subscriber cov;
  toaster_virtual_sequencer vseqr;

  int test_id;

  function new(string name = "toaster_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    agt   = toaster_agent::type_id::create("agt", this);
    scb    = toaster_scoreboard::type_id::create("scb", this);
    cov   = toaster_subscriber::type_id::create("cov", this);

    r_agnt = reset_agent::type_id::create("reset_agent", this);
    vseqr = toaster_virtual_sequencer::type_id::create("toaster_virtual_sequencer", this);

  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agt.mon.ap.connect(scb.mon_imp);
    agt.mon.ap.connect(cov.analysis_export);
    r_agnt.r_mon.r_ap.connect(scb.r_mon_imp);
    vseqr.main_seqr = agt.seqr;
    vseqr.rst_seqr = r_agnt.r_seqr;
  endfunction
endclass