class test_rsa_m_ge_n extends test_base;
  `uvm_component_utils(test_rsa_m_ge_n)

  extern function new(string name = "test_rsa_m_ge_n", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_rsa_m_ge_n


function test_rsa_m_ge_n::new(string name = "test_rsa_m_ge_n", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_rsa_m_ge_n::build_phase(uvm_phase phase);
  super.build_phase(phase);
  vseq_base #(cfg)::type_id::set_type_override(vseq_rsa_m_ge_n #(cfg)::get_type());
endfunction : build_phase