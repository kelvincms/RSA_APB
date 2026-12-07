class read_reg_seq #(type cfg = cfg_default) extends uvm_sequence #(seq_item #(cfg));
    `uvm_object_param_utils(read_reg_seq #(cfg))

     bit [cfg::ADDR_WIDTH-1:0] addr;        // entrada: quem chama preenche
     bit [cfg::DATA_WIDTH-1:0] data;        
     bit                       slv_error;   // saída

    extern function new(string name = "read_reg_seq");
    extern virtual task body();
endclass //read_reg_seq


function read_reg_seq::new(string name = "read_reg_seq");
    super.new(name);
endfunction : new


task read_reg_seq::body();
    
    seq_item #(cfg) item = seq_item #(cfg)::type_id::create("item");
    
    start_item(item);
    item.addr_s = addr;
    item.write_s = 1'b0;

    finish_item(item);
    slv_error = item.slv_error;
    data = item.data_s;

endtask : body