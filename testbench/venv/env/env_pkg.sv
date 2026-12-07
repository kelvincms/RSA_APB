package env_pkg;

// UVM_PKG
import uvm_pkg::*;
`include "uvm_macros.svh"

// AGENT_PKG
import agent_pkg::*;

// TOP_PKG
import top_pkg::*;

// Config antes -- > Instancia as outras classes e por fim o ENV conecta geral
`include "env_config.svh"

// Contexto para o ENV
`include "classes/scoreboard.svh"
`include "classes/vsequencer.svh"
`include "classes/rsa_coverage.svh"
// ENV
`include "env.svh"

endpackage : env_pkg
