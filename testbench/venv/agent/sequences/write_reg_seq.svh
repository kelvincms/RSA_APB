// Boiler plate pra realizar leitura/escrita

class write_reg_seq #(type cfg = cfg_default) extends uvm_sequence #(seq_item #(cfg));
    `uvm_object_param_utils(write_reg_seq #(cfg))

     bit [cfg::ADDR_WIDTH-1:0] addr;        
     bit [cfg::DATA_WIDTH-1:0] data;        
     bit                       slv_error;   // saída

    extern function new(string name = "write_reg_seq");
    extern virtual task body();

endclass //write_reg_seq


function write_reg_seq::new(string name = "write_reg_seq");
    super.new(name);
endfunction : new


task write_reg_seq::body();
    
    seq_item #(cfg) item = seq_item #(cfg)::type_id::create("item");
    
    start_item(item);
    item.addr_s = addr;
    item.write_s = 1'b1;
    item.data_s = data;
    finish_item(item);
    slv_error = item.slv_error;

endtask : body