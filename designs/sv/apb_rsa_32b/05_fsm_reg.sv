module fsm_reg 
    import apb_rsa_pkg::*;
    (
    // apb_input-output   
    input  logic pclk, presetn,
    input  logic psel, penable, pwrite,
    input  logic [11:0] paddr,
    input  logic [31:0] pwdata,
    output logic [31:0] prdata,
    output logic pready, pslverr, irq,
    
    //info_core
    input  logic [31:0] core_result,
    input  logic        core_done, core_error,
    output logic        core_load, core_rst,
    output logic [31:0] core_din
);

states_fsm current_state;
logic [1:0] ctrl_pulse;

// Módulo da FSM
reg_file regs (.*);
// Módulo dos REGs
fsm_reg_file fsm (.*);

endmodule