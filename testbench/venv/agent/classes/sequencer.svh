class sequencer #(type cfg = cfg_default) extends uvm_sequencer #(seq_item #(cfg));
    `uvm_component_param_utils(sequencer #(cfg))
    
    extern function new (string name = "sequencer",uvm_component parent = null);

endclass : sequencer 

function sequencer::new(string name = "sequencer",uvm_component parent = null);
    super.new(name,parent);
endfunction : new
