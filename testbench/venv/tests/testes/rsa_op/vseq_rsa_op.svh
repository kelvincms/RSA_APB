class vseq_rsa_op #(type cfg = cfg_default) extends vseq_base #(cfg);
    
    `uvm_object_param_utils(vseq_rsa_op #(cfg))

    extern function new(string name = "vseq_rsa_op");
    extern virtual task body();
endclass : vseq_rsa_op

function vseq_rsa_op::new(string name = "vseq_rsa_op");
    super.new(name);
endfunction : new

task vseq_rsa_op::body();
  bit [cfg::DATA_WIDTH-1:0] result;

  // e = 3: caso tipico (0x1a)
  write_reg(MSG_ADDR, 5);
  write_reg(EXP_ADDR, 3);
  write_reg(MOD_ADDR, 33);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);

  // e = 0: caminho CASE0 do core (resultado 1)
  write_reg(EXP_ADDR, 0);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);

  // e = 1: caminho CASE1 do core (resultado M mod n = 5)
  write_reg(EXP_ADDR, 1);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);

  // e = 300: expoente acima de 8 bits
  write_reg(EXP_ADDR, 300);
  write_reg(CTRL_ADDR, 1);
  wait_done();
  read_reg(RESULT_ADDR, result);

  `uvm_info(get_name(), $sformatf("Ultimo RESULT lido: 0x%0h", result), UVM_MEDIUM)
endtask : body





