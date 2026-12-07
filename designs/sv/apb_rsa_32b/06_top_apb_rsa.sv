module top_apb_rsa 
    import apb_rsa_pkg::*;
(
    input  logic pclk, presetn,
    input  logic psel, penable, pwrite,
    input  logic [11:0] paddr,
    input  logic [31:0] pwdata,
    output logic [31:0] prdata,
    output logic pready, pslverr, irq
);

    // Wires de ligação entre módulos
    logic [31:0] core_din, core_result;
    logic core_load, core_rst;
    
    logic core_done_raw, core_err_raw;
    logic core_done,core_error;
    // Decompomdo os sinais do RSA no formato da interface    
    assign core_done = core_done_raw && !core_err_raw; // Não houve erro
    assign core_error = core_done_raw && core_err_raw;

    fsm_reg u_fsm_reg (.*);

    rsa_core_32b u_core (
        .*,
        .core_clk   (pclk),
        .core_dout  (core_result),
        .core_done  (core_done_raw),
        .core_err   (core_err_raw),
        .core_clk_o ()                // não usada
    );


endmodule
