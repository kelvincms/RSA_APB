class test_id extends test_base;
    `uvm_component_utils(test_id)
    
    extern function new(string name = "test_id", uvm_component parent = null);
    extern virtual function void build_phase(uvm_phase phase);
endclass 

function test_id::new(string name ="test_id", uvm_component parent = null);
    super.new(name,parent);    
endfunction : new

function void test_id::build_phase(uvm_phase phase);
    super.build_phase(phase);

    vseq_base #(cfg)::type_id::set_type_override(vseq_id #(cfg)::get_type());
endfunction : build_phase