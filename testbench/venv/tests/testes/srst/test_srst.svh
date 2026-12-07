class test_srst extends test_base;
  `uvm_component_utils(test_srst)

  extern function new(string name = "test_srst", uvm_component parent = null);
  extern virtual function void build_phase(uvm_phase phase);
endclass : test_srst


function test_srst::new(string name = "test_srst", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void test_srst::build_phase(uvm_phase phase);
  super.build_phase(phase);

  // O scoreboard nao sabe lidar com operacao abortada: as checagens ficam na vseq
  env_config_h.has_scoreboard = 0;

  vseq_base #(cfg)::type_id::set_type_override(vseq_srst #(cfg)::get_type());
endfunction : build_phase