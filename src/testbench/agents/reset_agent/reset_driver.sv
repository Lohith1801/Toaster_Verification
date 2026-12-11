class reset_driver extends uvm_driver #(reset_seq_item);
  `uvm_component_utils(reset_driver)

  virtual toaster_interface vif;

  function new(string name = "reset_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual toaster_interface)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_full_name(), "virtual toaster_interface is not set in reset_driver!")
    end
  endfunction

  task run_phase(uvm_phase phase);
    reset_seq_item req;
    vif.rst_n <= 1'b1;

    forever begin
      seq_item_port.get_next_item(req);
      vif.rst_n <= req.rst_n;
      repeat (req.cycles) @(posedge vif.clk);
      seq_item_port.item_done();
    end
  endtask
endclass