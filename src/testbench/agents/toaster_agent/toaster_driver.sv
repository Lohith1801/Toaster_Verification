class toaster_driver extends uvm_driver #(seq_item);
  `uvm_component_utils(toaster_driver)

  seq_item tx;
  virtual toaster_interface vif;

  function new(string name = "toaster_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual toaster_interface)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_full_name(), "virtual toaster_interface is not set!")
    end
  endfunction

  task run_phase(uvm_phase phase);
    drive_idle_values();

    forever begin
      if (vif.rst_n === 1'b0) begin
        drive_idle_values();
        @(posedge vif.clk);
      end
      else begin
            seq_item_port.get_next_item(tx);
            drive_tx_signals(tx);
            seq_item_port.item_done();
        end
    end
  endtask

  task drive_idle_values();
    vif.drv_cb.start      <= 1'b0;
    vif.drv_cb.cancel     <= 1'b0;
    vif.drv_cb.bagel      <= 1'b0;
    vif.drv_cb.defrost    <= 1'b0;
    vif.drv_cb.reheat     <= 1'b0;
    vif.drv_cb.level      <= 3'd0;
    vif.drv_cb.temp       <= 8'd0;
    vif.drv_cb.temp_valid <= 1'b0;
  endtask

  task drive_tx_signals(seq_item tx);
    @(vif.drv_cb);
    if (vif.rst_n === 1'b0) begin
      drive_idle_values();
    end
    else begin
      vif.drv_cb.start      <= tx.start;
      vif.drv_cb.cancel     <= tx.cancel;
      vif.drv_cb.bagel      <= tx.bagel;
      vif.drv_cb.defrost    <= tx.defrost;
      vif.drv_cb.reheat     <= tx.reheat;
      vif.drv_cb.level      <= tx.level;
      vif.drv_cb.temp       <= tx.temp;
      vif.drv_cb.temp_valid <= tx.temp_valid;
    end
  endtask
endclass