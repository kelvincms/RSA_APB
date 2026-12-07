
package agent_pkg;

  // UVM_PKG
  import uvm_pkg::*;
  `include "uvm_macros.svh"
    
  // Classes
  `include "classes/cfg_default.svh"
  `include "classes/seq_item.svh"
  `include "sequences/read_reg_seq.svh"
  `include "sequences/write_reg_seq.svh"

  `include "classes/sequencer.svh"
  `include "classes/driver.svh"
  `include "classes/monitor.svh"
  `include "agent.svh"

endpackage : agent_pkg