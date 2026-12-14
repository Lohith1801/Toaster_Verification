class toaster_monitor extends uvm_monitor;
  `uvm_component_utils(toaster_monitor)

  virtual toaster_interface vif;
  uvm_analysis_port #(seq_item) ap;

  function new(string name = "toaster_monitor", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual toaster_interface)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_full_name(), "virtual toaster_interface is not set!")
    end
  endfunction

  task run_phase(uvm_phase phase);
    seq_item tx;

    forever begin
      tx = seq_item::type_id::create("tx", this);
      @(vif.mon_cb);
      tx.start  = vif.mon_cb.start;
      tx.cancel = vif.mon_cb.cancel;
      tx.bagel  = vif.mon_cb.bagel;
      tx.defrost = vif.mon_cb.defrost;
      tx.reheat  = vif.mon_cb.reheat;
      tx.level = vif.mon_cb.level;
      tx.temp= vif.mon_cb.temp;
      tx.temp_valid     = vif.mon_cb.temp_valid;
      tx.heater_outer_en = vif.mon_cb.heater_outer_en;
      tx.heater_inner_en = vif.mon_cb.heater_inner_en;
      tx.eject = vif.mon_cb.eject;
      tx.busy_led = vif.mon_cb.busy_led;
      tx.bagel_led = vif.mon_cb.bagel_led;
      tx.defrost_led = vif.mon_cb.defrost_led;
      tx.err_led = vif.mon_cb.err_led;
      tx.beep = vif.mon_cb.beep;
      ap.write(tx);
      // `uvm_info(get_full_name(),"Monitored data",UVM_LOW)
      //tx.print();
    end
  endtask
endclass