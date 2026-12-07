package test_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    import top_pkg::*;
    import agent_pkg::*;
    import env_pkg::*;
        
    //Sequencias
    `include "vseq_base.svh"
    `include "testes/read_id/vseq_id.svh"
    `include "testes/rsa_op/vseq_rsa_op.svh"
    `include "testes/rsa_op_random/vseq_rsa_op_random.svh"
    `include "testes/busy_reject/vseq_busy_reject.svh"
    `include "testes/srst/vseq_srst.svh"
    `include "testes/div_zero/vseq_div_zero.svh"
    `include "testes/ro_write/vseq_ro_write.svh"
    `include "testes/w1c_ier/vseq_w1c_ier.svh"
    `include "testes/reset/vseq_reset.svh"
    `include "testes/rsa_m_ge_n/vseq_rsa_m_ge_n.svh"
    // Ids
    `include "test_base.svh"
    `include "testes/read_id/test_id.svh"
    `include "testes/rsa_op/test_rsa_op.svh"
    `include "testes/rsa_op_random/test_rsa_op_random.svh"
    `include "testes/busy_reject/test_busy_reject.svh"
    `include "testes/srst/test_srst.svh"
    `include "testes/div_zero/test_div_zero.svh"
    `include "testes/ro_write/test_ro_write.svh"
    `include "testes/w1c_ier/test_w1c_ier.svh"
    `include "testes/reset/test_reset.svh"
    `include "testes/rsa_m_ge_n/test_rsa_m_ge_n.svh"
endpackage : test_pkg