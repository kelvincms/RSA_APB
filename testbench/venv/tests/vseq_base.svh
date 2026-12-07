class vseq_base #(type cfg = cfg_default) extends uvm_sequence;
  `uvm_object_param_utils(vseq_base #(cfg))
  `uvm_declare_p_sequencer(vsequencer #(cfg))

  rand bit [cfg::DATA_WIDTH-1:0] m, e, n;

  // Interface APB: usada so pra dirigir o reset
  virtual apb_if #(cfg::ADDR_WIDTH, cfg::DATA_WIDTH) vif;

  constraint c_mod { n != 0; }
  constraint c_exp { e < 256; }
  constraint c_msg { m < n; }

  extern function new(string name = "vseq_base");
  extern virtual task body();
  extern virtual task write_reg(bit [cfg::ADDR_WIDTH-1:0] addr, bit [cfg::DATA_WIDTH-1:0] data);
  extern virtual task read_reg(bit [cfg::ADDR_WIDTH-1:0] addr, output bit [cfg::DATA_WIDTH-1:0] data);
  extern virtual task wait_done(int max_polls = 100000);
  extern virtual task write_reg_chk(bit [cfg::ADDR_WIDTH-1:0] addr, bit [cfg::DATA_WIDTH-1:0] data, bit exp_err);
  extern virtual task read_reg_chk(bit [cfg::ADDR_WIDTH-1:0] addr, bit [cfg::DATA_WIDTH-1:0] exp_data);
  extern virtual task apply_reset(int cycles = 10);
endclass : vseq_base


function vseq_base::new(string name = "vseq_base");
  super.new(name);
endfunction : new


task vseq_base::body();
  bit [cfg::DATA_WIDTH-1:0] id;

  read_reg(ID_ADDR, id);
  `uvm_info(get_name(), $sformatf("ID lido: 0x%0h", id), UVM_MEDIUM)
endtask : body


task vseq_base::write_reg(bit [cfg::ADDR_WIDTH-1:0] addr, bit [cfg::DATA_WIDTH-1:0] data);
  write_reg_seq #(cfg) seq = write_reg_seq #(cfg)::type_id::create("seq");

  seq.addr = addr;
  seq.data = data;
  seq.start(p_sequencer.apb_sqr, this);
endtask : write_reg


task vseq_base::read_reg(bit [cfg::ADDR_WIDTH-1:0] addr, output bit [cfg::DATA_WIDTH-1:0] data);
  read_reg_seq #(cfg) seq = read_reg_seq #(cfg)::type_id::create("seq");

  seq.addr = addr;
  seq.start(p_sequencer.apb_sqr, this);
  data = seq.data;
endtask : read_reg


task vseq_base::wait_done(int max_polls = 100000);
  bit [cfg::DATA_WIDTH-1:0] status;

  repeat (max_polls) begin   // ate max_polls leituras do STATUS (~3 ciclos cada)
    read_reg(STATUS_ADDR, status);
    if (status[1] || status[2])   // DONE (bit 1) ou ERROR (bit 2)
      return;
  end

  `uvm_error(get_name(), $sformatf("Timeout: DONE/ERROR nao subiu em %0d leituras", max_polls))
endtask : wait_done


task vseq_base::write_reg_chk(bit [cfg::ADDR_WIDTH-1:0] addr, bit [cfg::DATA_WIDTH-1:0] data, bit exp_err);
  write_reg_seq #(cfg) seq = write_reg_seq #(cfg)::type_id::create("seq");

  seq.addr = addr;
  seq.data = data;
  seq.start(p_sequencer.apb_sqr, this);

  if (seq.slv_error != exp_err)
    `uvm_error(get_name(), $sformatf("Escrita em 0x%0h: PSLVERR=%0b, esperado %0b", addr, seq.slv_error, exp_err))
endtask : write_reg_chk


task vseq_base::read_reg_chk(bit [cfg::ADDR_WIDTH-1:0] addr, bit [cfg::DATA_WIDTH-1:0] exp_data);
  bit [cfg::DATA_WIDTH-1:0] data;

  read_reg(addr, data);

  if (data != exp_data)
    `uvm_error(get_name(), $sformatf("Leitura em 0x%0h: 0x%0h, esperado 0x%0h", addr, data, exp_data))
  else
    `uvm_info(get_name(), $sformatf("Leitura em 0x%0h OK: 0x%0h", addr, data), UVM_HIGH)
endtask : read_reg_chk


task vseq_base::apply_reset(int cycles = 10);
  // Pega a interface no config_db na primeira vez (mesmo recado do driver e do monitor)
  if (vif == null)
    if (!uvm_config_db #(virtual apb_if #(cfg::ADDR_WIDTH, cfg::DATA_WIDTH))::get(
          p_sequencer, "", "apb_vif", vif))
      `uvm_fatal(get_name(), "apb_vif indefinido: nao da pra aplicar reset")

  `uvm_info(get_name(), $sformatf("Aplicando PRESETn por %0d ciclos", cycles), UVM_MEDIUM)

  @(negedge vif.pclk);
  vif.presetn <= 1'b0;
  repeat (cycles) @(posedge vif.pclk);
  @(negedge vif.pclk);
  vif.presetn <= 1'b1;
  @(posedge vif.pclk);
endtask : apply_reset