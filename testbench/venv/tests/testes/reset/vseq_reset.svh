class vseq_reset #(type cfg = cfg_default) extends vseq_base #(cfg);
  `uvm_object_param_utils(vseq_reset #(cfg))

  extern function new(string name = "vseq_reset");
  extern virtual task body();
endclass : vseq_reset


function vseq_reset::new(string name = "vseq_reset");
  super.new(name);
endfunction : new


task vseq_reset::body();
  // 1. Valores de reset de power-on
  read_reg_chk(CTRL_ADDR,   0);
  read_reg_chk(STATUS_ADDR, 0);
  read_reg_chk(IER_ADDR,    0);
  read_reg_chk(MSG_ADDR,    0);
  read_reg_chk(EXP_ADDR,    0);
  read_reg_chk(MOD_ADDR,    0);
  read_reg_chk(RESULT_ADDR, 0);
  read_reg_chk(ID_ADDR,     32'h5253_0200);

  // 2. Escreve um valor e confere que ele ficou
  write_reg(MSG_ADDR, 32'hFFFF_FFFF);
  read_reg_chk(MSG_ADDR, 32'hFFFF_FFFF);

  // 3. Reset externo no meio da simulacao
  apply_reset(10);

  // 4. O registrador voltou ao valor de reset
  read_reg_chk(MSG_ADDR, 0);
endtask : body