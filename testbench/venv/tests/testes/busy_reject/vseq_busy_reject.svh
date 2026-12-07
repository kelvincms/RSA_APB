class vseq_busy_reject #(type cfg = cfg_default) extends vseq_base #(cfg);
  `uvm_object_param_utils(vseq_busy_reject #(cfg))

  extern function new(string name = "vseq_busy_reject");
  extern virtual task body();
endclass : vseq_busy_reject


function vseq_busy_reject::new(string name = "vseq_busy_reject");
  super.new(name);
endfunction : new


task vseq_busy_reject::body();
  bit [cfg::DATA_WIDTH-1:0] status, result;

  // Operacao longa: e grande deixa o core ocupado por milhares de ciclos
  write_reg(MSG_ADDR, 7);
  write_reg(EXP_ADDR, 200);
  write_reg(MOD_ADDR, 1009);
  write_reg(CTRL_ADDR, 1);

  // Confirma que o core esta ocupado, senao o teste nao prova nada
  read_reg(STATUS_ADDR, status);
  if (!status[0])
    `uvm_error(get_name(), "BUSY nao subiu depois do START")

  // Com BUSY: todas devem ser recusadas
  write_reg_chk(MSG_ADDR,  32'hDEAD_BEEF, 1);
  write_reg_chk(EXP_ADDR,  32'hDEAD_BEEF, 1);
  write_reg_chk(MOD_ADDR,  32'hDEAD_BEEF, 1);
  write_reg_chk(CTRL_ADDR, 1,             1);

  // O resultado tem que ser o dos operandos originais (o scoreboard confere)
  wait_done();
  read_reg(RESULT_ADDR, result);
  `uvm_info(get_name(), $sformatf("RESULT depois das escritas recusadas: 0x%0h", result), UVM_MEDIUM)
endtask : body