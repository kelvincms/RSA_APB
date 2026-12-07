class test_ro_write extends test_base;
  `uvm_component_utils(test_ro_write)

  extern function new(string name = "test_ro_write", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_ro_write


function test_ro_write::new(string name = "test_ro_write", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_ro_write::build_phase(uvm_phase phase);
  super.build_phase(phase);
  vseq_base #(cfg)::type_id::set_type_override(vseq_ro_write #(cfg)::get_type());
endfunction : build_phase