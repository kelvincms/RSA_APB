class vseq_w1c_ier #(type cfg = cfg_default) extends vseq_base #(cfg);
  `uvm_object_param_utils(vseq_w1c_ier #(cfg))

  extern function new(string name = "vseq_w1c_ier");
  extern virtual task body();
endclass : vseq_w1c_ier


function vseq_w1c_ier::new(string name = "vseq_w1c_ier");
  super.new(name);
endfunction : new


task vseq_w1c_ier::body();

  // 1. IER: as quatro combinacoes de done_ie e err_ie, com leitura de volta
  for (int i = 0; i < 4; i++) begin
    write_reg(IER_ADDR, i);
    read_reg_chk(IER_ADDR, i);
  end
  write_reg(IER_ADDR, 3);  

  // 2. DONE: acende ao fim de uma operacao normal
  write_reg(MSG_ADDR, 5);
  write_reg(EXP_ADDR, 3);
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg_chk(STATUS_ADDR, 3'b010);

  write_reg(STATUS_ADDR, 3'b000);      // escrever 0 nao limpa nada
  read_reg_chk(STATUS_ADDR, 3'b010);

  write_reg(STATUS_ADDR, 3'b100);      // limpar ERROR nao mexe no DONE
  read_reg_chk(STATUS_ADDR, 3'b010);

  write_reg(STATUS_ADDR, 3'b010);      // limpar DONE
  read_reg_chk(STATUS_ADDR, 3'b000);

  // 3. Limpar os dois de uma vez
  write_reg(CTRL_ADDR, 1);
  wait_done();
  write_reg(STATUS_ADDR, 3'b110);
  read_reg_chk(STATUS_ADDR, 3'b000);

  // 4. ERROR: acende com n = 0
  write_reg(MOD_ADDR, 0);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg_chk(STATUS_ADDR, 3'b100);

  write_reg(STATUS_ADDR, 3'b010);      // limpar DONE nao mexe no ERROR
  read_reg_chk(STATUS_ADDR, 3'b100);

  write_reg(STATUS_ADDR, 3'b100);      // limpar ERROR
  read_reg_chk(STATUS_ADDR, 3'b000);

    // Desliga as interrupcoes: o bit 1 do IER tambem precisa descer
  write_reg(IER_ADDR, 0);
  read_reg_chk(IER_ADDR, 0);
endtask : body