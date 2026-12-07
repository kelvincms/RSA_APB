class test_rsa_op_random extends test_base;
    `uvm_component_utils(test_rsa_op_random)
    
    extern function new(string name = "test_rsa_op_random", uvm_component parent = null);
    extern virtual function void build_phase(uvm_phase phase);
endclass : test_rsa_op_random 

function test_rsa_op_random::new(string name ="test_rsa_op_random", uvm_component parent = null);
    super.new(name,parent);    
endfunction : new

function void test_rsa_op_random::build_phase(uvm_phase phase);
    super.build_phase(phase);

    vseq_base #(cfg)::type_id::set_type_override(vseq_rsa_op_random #(cfg)::get_type());
endfunction : build_phase
