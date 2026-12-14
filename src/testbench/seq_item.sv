class seq_item extends uvm_sequence_item;
  rand bit        start;
  rand bit        cancel;
  rand bit        bagel;
  rand bit        defrost;
  rand bit        reheat;
  rand bit [2:0]  level;
  rand bit [7:0]  temp;
  rand bit        temp_valid;

  logic           heater_outer_en;
  logic           heater_inner_en;
  logic           eject;
  logic           busy_led;
  logic           rst_n;
  logic           bagel_led;
  logic           defrost_led;
  logic           err_led;
  logic           beep;
  

  constraint temp_range {
    soft temp dist { [0:249] :/ 98, [250:255] := 2 };
  }

  constraint level_range{
    soft level dist{0:=2, [1:7]:/98};
  }

  `uvm_object_utils_begin(seq_item)
    `uvm_field_int(start,           UVM_ALL_ON)
    `uvm_field_int(cancel,          UVM_ALL_ON)
    `uvm_field_int(bagel,           UVM_ALL_ON)
    `uvm_field_int(defrost,         UVM_ALL_ON)
    `uvm_field_int(reheat,          UVM_ALL_ON)
    `uvm_field_int(level,           UVM_ALL_ON)
    `uvm_field_int(temp,            UVM_ALL_ON)
    `uvm_field_int(temp_valid,      UVM_ALL_ON)
    `uvm_field_int(heater_outer_en, UVM_ALL_ON)
    `uvm_field_int(heater_inner_en, UVM_ALL_ON)
    `uvm_field_int(eject,           UVM_ALL_ON)
    `uvm_field_int(busy_led,        UVM_ALL_ON)
    `uvm_field_int(bagel_led,       UVM_ALL_ON)
    `uvm_field_int(defrost_led,     UVM_ALL_ON)
    `uvm_field_int(err_led,         UVM_ALL_ON)
    `uvm_field_int(beep,            UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "seq_item");
    super.new(name);
  endfunction
endclass