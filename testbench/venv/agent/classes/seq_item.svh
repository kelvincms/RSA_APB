// Addr | Data | Write
class seq_item #(type cfg = cfg_default) extends uvm_sequence_item;
`uvm_object_param_utils (seq_item #(cfg))

rand bit [cfg::ADDR_WIDTH-1:0] addr_s;
rand bit [cfg::DATA_WIDTH-1:0] data_s;
rand bit write_s;
bit slv_error;

extern function new(string name = "seq_item");

endclass : seq_item

function seq_item::new(string name = "seq_item");
 super.new(name);
    
endfunction : new