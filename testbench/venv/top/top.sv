`timescale 1ns/1ns
`include "uvm_macros.svh"  

module top;

/// UVM PACKAGE

import uvm_pkg::*;

/// TOP PACKAGE

import top_pkg::*;

/// TEST PACKAGE
import test_pkg::*;

// Test Harness
top_th th();

// UVM CONFIGURATION/RUN

initial begin

uvm_config_db #(virtual apb_if #(ADDR_WIDTH,DATA_WIDTH) )::set(
    .cntxt(uvm_root::get()),
    .inst_name("*"),
    .field_name("apb_vif"),
    .value(th.apb_if_h)
); // IF = Interface


uvm_config_db #(virtual rsa_if)::set(
    .cntxt(uvm_root::get()),
    .inst_name("*"),
    .field_name("rsa_vif"),
    .value(th.rsa_if_h)
); // IF = Interface


run_test();


end

endmodule : top