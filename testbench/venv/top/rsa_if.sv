////////////////////////////////////////////////
// Curso de Verificação de Circuitos Digitais
// Outubro 2026
// Description: Verification environment using direct testcases
// DUT: RSA_APB
////////////////////////////////////////////////

`timescale 1ns/1ns

interface rsa_if 

(
    input logic pclk    
);
    logic irq;

endinterface : rsa_if


