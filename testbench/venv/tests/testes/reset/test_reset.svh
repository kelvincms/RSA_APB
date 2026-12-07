class test_reset extends test_base;
  `uvm_component_utils(test_reset)

  extern function new(string name = "test_reset", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_reset


function test_reset::new(string name = "test_reset", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_reset::build_phase(uvm_phase phase);
  super.build_phase(phase);
  vseq_base #(cfg)::type_id::set_type_override(vseq_reset #(cfg)::get_type());
endfunction : build_phase