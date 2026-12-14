class base_test extends uvm_test;
  `uvm_component_utils(base_test)

  toaster_env env;

  function new(string name = "base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = toaster_env::type_id::create("env", this);
    uvm_config_db#(int)::set(this,"*","test_id",0);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_top.print_topology();
  endfunction
endclass


class bagel_test extends base_test;
  `uvm_component_utils(bagel_test)

  virtual_sequence s1;
  function new(string name = "bagel_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    base_sequence::type_id::set_type_override(start_bagel_seq::get_type());
    base_reset_sequence::type_id::set_type_override(no_reset_sequence::get_type());
    super.build_phase(phase);
    uvm_config_db#(int)::set(this, "*", "test_id", 1);
  endfunction

  task run_phase(uvm_phase phase);
    s1 = virtual_sequence::type_id::create("s1");
    phase.raise_objection(this);
    s1.start(env.vseqr);
    phase.drop_objection(this);
  endtask
endclass



