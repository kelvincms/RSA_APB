class vseq_rsa_op_random #(type cfg = cfg_default) extends vseq_base #(cfg);
    `uvm_object_param_utils(vseq_rsa_op_random #(cfg))

    int unsigned n_ops = 100;

    extern function new(string name = "vseq_rsa_op_random");
    extern virtual task body();

endclass : vseq_rsa_op_random

function vseq_rsa_op_random::new(string name = "vseq_rsa_op_random");
    super.new(name);
endfunction : new

task vseq_rsa_op_random::body();

    bit [cfg::DATA_WIDTH-1:0] result;
    repeat(n_ops) begin
        

    if (!randomize()) begin
       `uvm_fatal(get_name(), "Constraints impossiveis de satisfazer")
    end

    write_reg(MSG_ADDR, m);
    write_reg(EXP_ADDR, e);
    write_reg(MOD_ADDR, n);

    write_reg(CTRL_ADDR,1);
    
    wait_done();
    
    read_reg(RESULT_ADDR,result);
    `uvm_info(get_name(),$sformatf("m=0x%0h e=%0d n=0x%0h -> result=0x%0h", m, e, n, result),  UVM_MEDIUM) // Grau de informação do UVM não deveria ser settado em algum lugar pra gente ter um valro configurável/fixo?
    end

endtask : body





