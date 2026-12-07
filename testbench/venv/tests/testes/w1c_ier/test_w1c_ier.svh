class test_w1c_ier extends test_base;
  `uvm_component_utils(test_w1c_ier)

  extern function new(string name = "test_w1c_ier", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_w1c_ier


function test_w1c_ier::new(string name = "test_w1c_ier", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_w1c_ier::build_phase(uvm_phase phase);
  super.build_phase(phase);
  vseq_base #(cfg)::type_id::set_type_override(vseq_w1c_ier #(cfg)::get_type());
endfunction : build_phase