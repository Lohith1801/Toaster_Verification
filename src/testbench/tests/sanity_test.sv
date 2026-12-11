class base_test extends uvm_test;
  `uvm_component_utils(base_test)

  toaster_env env;

  function new(string name = "base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = toaster_env::type_id::create("env", this);
    `uvm_config_db#(int)::set(this,"*","test_id",0);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_top.print_topology();
  endfunction
endclass


class begal_test extends base_test;
  `uvm_component_utils(begal_test)

  toaster_env env;

  start_bagel_seq s1;  
  function new(string name = "begal_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = toaster_env::type_id::create("env", this);
    uvm_config_db#(int)::set(this, "*", "test_id", 1);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    s1 = begal_test_sequence::type_id::create("s1");
    s1.start(env.agt.seqr);
    phase.drop_objection(this);
  endtask
endclass



