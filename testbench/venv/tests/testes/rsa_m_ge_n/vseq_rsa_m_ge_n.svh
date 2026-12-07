class vseq_rsa_m_ge_n #(type cfg = cfg_default) extends vseq_rsa_op_random #(cfg);
  `uvm_object_param_utils(vseq_rsa_m_ge_n #(cfg))

  // Substitui a constraint de mesmo nome da vseq_base
  constraint c_msg { m >= n; }

  extern function new(string name = "vseq_rsa_m_ge_n");
  extern virtual task body();
endclass : vseq_rsa_m_ge_n


function vseq_rsa_m_ge_n::new(string name = "vseq_rsa_m_ge_n");
  super.new(name);
  n_ops = 20;
endfunction : new


task vseq_rsa_m_ge_n::body();
  bit [cfg::DATA_WIDTH-1:0] result;

  // Caso de borda: M = N (resultado 0)
  write_reg(MSG_ADDR, 33);
  write_reg(EXP_ADDR, 3);
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);

  // Laco aleatorio herdado, agora com M >= N
  super.body();
endtask : body