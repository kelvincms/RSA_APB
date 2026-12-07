////////////////////////////////////////////////
// Curso de Verificação de Circuitos Digitais
// Outubro 2026
// Description: Verification environment using direct testcases
// DUT: RSA_APB
////////////////////////////////////////////////

`timescale 1ns/1ns

interface apb_if 
#(
parameter ADDR_WIDTH = 32,
parameter DATA_WIDTH = 32
)
(    
    // Signals
    input logic pclk
);
    logic presetn;
    logic psel; 
    logic penable; 
    logic pwrite;
    logic [ADDR_WIDTH-1:0] paddr;
    logic [DATA_WIDTH-1:0] pwdata;
    logic [DATA_WIDTH-1:0] prdata;
    logic pready;
    logic pslverr;    
endinterface : apb_if


