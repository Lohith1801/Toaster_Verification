`include "./toaster_scoreboard.sv"
`include "./toaster_subscriber"

class toaster_env extends uvm_env;
  `uvm_component_utils(toaster_env)

  toaster_agent agt;
  toaster_scoreboard scb;
  toaster_subscriber cov;

  function new(string name = "toaster_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    agt   = toaster_agent::type_id::create("agt", this);
    scb    = toaster_scoreboard::type_id::create("scb", this);
    cov   = toaster_subscriber::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    
    agt.ap.connect(scb.mon_imp);
    agt.ap.connect(cov.analysis_export);
  endfunction
endclass