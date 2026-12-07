class test_div_zero extends test_base;
  `uvm_component_utils(test_div_zero)

  extern function new(string name = "test_div_zero", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_div_zero


function test_div_zero::new(string name = "test_div_zero", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_div_zero::build_phase(uvm_phase phase);
  super.build_phase(phase);
  vseq_base #(cfg)::type_id::set_type_override(vseq_div_zero #(cfg)::get_type());
endfunction : build_phase