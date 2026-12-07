class vseq_ro_write #(type cfg = cfg_default) extends vseq_base #(cfg);
  `uvm_object_param_utils(vseq_ro_write #(cfg))

  extern function new(string name = "vseq_ro_write");
  extern virtual task body();
endclass : vseq_ro_write


function vseq_ro_write::new(string name = "vseq_ro_write");
  super.new(name);
endfunction : new


task vseq_ro_write::body();
  bit [cfg::DATA_WIDTH-1:0] data;

  // Registradores somente leitura: escrita recusada
  write_reg_chk(RESULT_ADDR, 32'hDEAD_BEEF, 1);
  write_reg_chk(ID_ADDR,     32'hDEAD_BEEF, 1);

  // Enderecos fora do mapa: escrita recusada
  write_reg_chk(12'h020, 32'hDEAD_BEEF, 1);
  write_reg_chk(12'h100, 32'hDEAD_BEEF, 1);
  write_reg_chk(12'hFFC, 32'hDEAD_BEEF, 1);

  // Nada pode ter mudado (o scoreboard confere os dois)
  read_reg(RESULT_ADDR, data);   // continua o valor de reset, 0
  read_reg(ID_ADDR, data);       // continua 0x5253_0200
  
  // Leitura de endereco reservado: volta 0
  read_reg_chk(12'h020, 0);

  // Escrita de 0 no CTRL: comando vazio, aceito, nada acontece
  write_reg_chk(CTRL_ADDR, 0, 0);
  read_reg_chk(STATUS_ADDR, 0);

  // EXP com os bits em 1, sem START: exercita o registrador inteiro
  write_reg(EXP_ADDR, 32'hFFFF_FFFF);
  read_reg_chk(EXP_ADDR, 32'hFFFF_FFFF);
  
  // Acesso desalinhado: os bits [1:0] sao ignorados, cai no registrador alinhado (MSG)
  write_reg_chk(12'h00F, 32'h1234_5678, 0);   // escrita em 0x00F aceita, sem PSLVERR
  read_reg_chk(12'h00C, 32'h1234_5678);       // o valor esta no MSG
  read_reg_chk(12'h00E, 32'h1234_5678);       // leitura desalinhada tambem enxerga o MSG
endtask : body