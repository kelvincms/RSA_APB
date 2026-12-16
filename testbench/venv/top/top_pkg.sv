// Período do pclk: o run_uvm.sh e o run_sdf.sh passam o do SDC do modo Functional
// (-define PCLK_PERIOD_NS=...); sem o define, vale o padrão abaixo
`ifndef PCLK_PERIOD_NS
`define PCLK_PERIOD_NS 4.0
`endif

package top_pkg;

    localparam integer DATA_WIDTH = 32;
    localparam integer ADDR_WIDTH = 12;
    localparam real    CLOCK_PERIOD_NS = `PCLK_PERIOD_NS;   // período do pclk em ns; precisa de timescale 1ns/1ps

    // Address Mapping (Datasheet 5)
    localparam logic [ADDR_WIDTH-1:0] CTRL_ADDR   = 12'h000;
    localparam logic [ADDR_WIDTH-1:0] STATUS_ADDR = 12'h004;
    localparam logic [ADDR_WIDTH-1:0] IER_ADDR    = 12'h008;
    localparam logic [ADDR_WIDTH-1:0] MSG_ADDR    = 12'h00C;
    localparam logic [ADDR_WIDTH-1:0] EXP_ADDR    = 12'h010;
    localparam logic [ADDR_WIDTH-1:0] MOD_ADDR    = 12'h014;
    localparam logic [ADDR_WIDTH-1:0] RESULT_ADDR = 12'h018;
    localparam logic [ADDR_WIDTH-1:0] ID_ADDR     = 12'h01C;

`include "cfg_rsa.svh"

endpackage : top_pkg
