class reset_monitor extends uvm_monitor;
  `uvm_component_utils(reset_monitor)

  virtual toaster_interface vif;
  uvm_analysis_port #(reset_seq_item) r_ap;

  function new(string name = "reset_monitor", uvm_component parent = null);
    super.new(name, parent);
    r_ap = new("r_ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual toaster_interface)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_full_name(), "virtual toaster_interface is not set in reset_monitor!")
    end
  endfunction

  task run_phase(uvm_phase phase);
    reset_seq_item item;
    forever begin
      @(vif.mon_cb);
      item = reset_seq_item::type_id::create("item", this);
      item.rst_n  = vif.rst_n;
      r_ap.write(item);
    end
  endtask
endclass