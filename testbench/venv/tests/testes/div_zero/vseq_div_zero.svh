class vseq_div_zero #(type cfg = cfg_default) extends vseq_base #(cfg);
  `uvm_object_param_utils(vseq_div_zero #(cfg))

  extern function new(string name = "vseq_div_zero");
  extern virtual task body();
endclass : vseq_div_zero


function vseq_div_zero::new(string name = "vseq_div_zero");
  super.new(name);
endfunction : new


task vseq_div_zero::body();
  bit [cfg::DATA_WIDTH-1:0] status, result;

  // 1. Operacao de referencia: deixa um RESULT conhecido (0x1a)
  write_reg(MSG_ADDR, 5);
  write_reg(EXP_ADDR, 3);
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);

  // 2. Divisao por zero: o START e aceito, o core detecta o erro
  write_reg(MOD_ADDR, 0);
  write_reg_chk(CTRL_ADDR, 1, 0);
  wait_done();

  // 3. STATUS: ERROR aceso, BUSY apagado
  read_reg(STATUS_ADDR, status);
  if (!status[2])
    `uvm_error(get_name(), $sformatf("ERROR nao acendeu com n = 0 (STATUS = 0x%0h)", status))
  if (status[0])
    `uvm_error(get_name(), $sformatf("BUSY continua aceso depois do erro (STATUS = 0x%0h)", status))

  // 4. RESULT tem que manter o valor anterior (o scoreboard confere)
  read_reg(RESULT_ADDR, result);

  // 5. Limpa o ERROR (W1C no bit 2) e confere
  write_reg(STATUS_ADDR, 3'b100);
  read_reg(STATUS_ADDR, status);
  if (status[2])
    `uvm_error(get_name(), "ERROR nao foi limpo pela escrita W1C")

  // 6. O core volta a funcionar com n valido
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);
endtask : body