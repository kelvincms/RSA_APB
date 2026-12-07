class vseq_id #(type cfg = cfg_default) extends vseq_base #(cfg);
    
    `uvm_object_param_utils(vseq_id #(cfg))

    extern function new(string name = "vseq_id");
    extern virtual task body();
endclass : vseq_id

function vseq_id::new(string name = "vseq_id");
    super.new(name);
endfunction : new


task vseq_id::body();

  bit [cfg::DATA_WIDTH-1:0] id;
  write_reg_seq #(cfg)      wr;

  read_reg(ID_ADDR, id);

  wr = write_reg_seq #(cfg)::type_id::create("wr");
  wr.addr = ID_ADDR;
  wr.data = 32'hDEAD_BEEF;      
  wr.start(p_sequencer.apb_sqr, this);

  if (!wr.slv_error)
    `uvm_error(get_name(), "Escrita no ID nao gerou PSLVERR")
  else
    `uvm_info(get_name(), "Escrita no ID recusada com PSLVERR, como esperado", UVM_MEDIUM)

  read_reg(ID_ADDR, id);
  `uvm_info(get_name(), $sformatf("ID depois da tentativa de escrita: 0x%0h", id), UVM_MEDIUM)
endtask : body




