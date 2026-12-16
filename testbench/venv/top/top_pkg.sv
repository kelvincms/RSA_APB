package top_pkg;

    localparam integer DATA_WIDTH = 32;
    localparam integer ADDR_WIDTH = 12;
    localparam real    CLOCK_PERIOD_NS = 2.5;   // período do pclk em ns (2,5 ns = 400 MHz); precisa de timescale 1ns/1ps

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
