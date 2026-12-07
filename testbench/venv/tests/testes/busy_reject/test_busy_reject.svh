class test_busy_reject extends test_base;
  `uvm_component_utils(test_busy_reject)

  extern function new(string name = "test_busy_reject", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_busy_reject


function test_busy_reject::new(string name = "test_busy_reject", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_busy_reject::build_phase(uvm_phase phase);
  super.build_phase(phase);
  vseq_base #(cfg)::type_id::set_type_override(vseq_busy_reject #(cfg)::get_type());
endfunction : build_phase