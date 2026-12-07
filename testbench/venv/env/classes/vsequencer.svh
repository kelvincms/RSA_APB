class vsequencer #(type cfg = cfg_default) extends uvm_sequencer;
    `uvm_component_param_utils(vsequencer #(cfg))
     uvm_sequencer_base apb_sqr;  

    extern function new (string name = "vsequencer",uvm_component parent = null);

endclass : vsequencer 

function vsequencer::new(string name = "vsequencer",uvm_component parent = null);
    super.new(name,parent);
endfunction : new


