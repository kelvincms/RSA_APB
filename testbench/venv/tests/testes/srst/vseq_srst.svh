class vseq_srst #(type cfg = cfg_default) extends vseq_base #(cfg);
  `uvm_object_param_utils(vseq_srst #(cfg))

  extern function new(string name = "vseq_srst");
  extern virtual task body();
endclass : vseq_srst


function vseq_srst::new(string name = "vseq_srst");
  super.new(name);
endfunction : new


task vseq_srst::body();
  bit [cfg::DATA_WIDTH-1:0] status;

  // 1. Operacao de referencia: deixa um RESULT conhecido (5^3 mod 33 = 0x1a)
  write_reg(MSG_ADDR, 5);
  write_reg(EXP_ADDR, 3);
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg_chk(RESULT_ADDR, 32'h1A);

  // 2. Operacao longa
  write_reg(MSG_ADDR, 7);
  write_reg(EXP_ADDR, 200);
  write_reg(MOD_ADDR, 1009);
  write_reg(CTRL_ADDR, 1);

  read_reg(STATUS_ADDR, status);
  if (!status[0])
    `uvm_error(get_name(), "BUSY nao subiu depois do START")

  // 3. SRST no meio da operacao (aceito, sem PSLVERR)
  write_reg_chk(CTRL_ADDR, 2'b10, 0);

  // 4. STATUS limpo, RESULT intacto, operandos mantidos
  read_reg_chk(STATUS_ADDR, 0);
  read_reg_chk(RESULT_ADDR, 32'h1A);
  read_reg_chk(MSG_ADDR, 7);
  read_reg_chk(EXP_ADDR, 200);
  read_reg_chk(MOD_ADDR, 1009);

  // 5. START e SRST juntos: o SRST vence, nada comeca
  write_reg_chk(CTRL_ADDR, 2'b11, 0);
  read_reg_chk(STATUS_ADDR, 0);

  // 6. O core volta a funcionar depois do SRST
  write_reg(MSG_ADDR, 5);
  write_reg(EXP_ADDR, 3);
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg_chk(RESULT_ADDR, 32'h1A);

  // 7. Expoente com todos os bits em 1: carrega no core e aborta com SRST
  write_reg(EXP_ADDR, 32'hFFFF_FFFF);
  write_reg(CTRL_ADDR, 1);
  read_reg(STATUS_ADDR, status);
  if (!status[0])
    `uvm_error(get_name(), "BUSY nao subiu com e = 0xFFFF_FFFF")
  write_reg_chk(CTRL_ADDR, 2'b10, 0);
  read_reg_chk(STATUS_ADDR, 0);

  // 8. Operacao normal depois: o e_reg volta a um valor pequeno (bits altos descem)
  write_reg(EXP_ADDR, 3);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg_chk(RESULT_ADDR, 32'h1A);

endtask : body