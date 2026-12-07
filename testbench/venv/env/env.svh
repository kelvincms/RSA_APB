class env #(type cfg = cfg_default) extends uvm_env;
  `uvm_component_param_utils(env #(cfg))

  env_config   #(cfg) env_config_h;
  vsequencer   #(cfg) vsequencer_h;
  scoreboard   #(cfg) scoreboard_h;
  rsa_coverage #(cfg) coverage_h;
  agent        #(cfg) agent_h;

  extern function new(string name = "env", uvm_component parent = null);
  extern function void build_phase(uvm_phase phase);
  extern function void connect_phase(uvm_phase phase);

endclass : env


function env::new(string name = "env", uvm_component parent = null);
  super.new(name, parent);
endfunction : new


function void env::build_phase(uvm_phase phase);
  super.build_phase(phase);

  if (!uvm_config_db #(env_config #(cfg))::get(
        .cntxt     (this),
        .inst_name (""),
        .field_name("env_config"),
        .value     (env_config_h)
      ))
    `uvm_fatal(get_name(), "env_config_h not defined")

  vsequencer_h = vsequencer #(cfg)::type_id::create("vsequencer_h", this);

  if (env_config_h.has_scoreboard)
    scoreboard_h = scoreboard #(cfg)::type_id::create("scoreboard_h", this);

  coverage_h = rsa_coverage #(cfg)::type_id::create("coverage_h", this);

  agent_h = agent #(cfg)::type_id::create("agent_h", this);
endfunction : build_phase


function void env::connect_phase(uvm_phase phase);
  super.connect_phase(phase);

  if (env_config_h.has_scoreboard)
    agent_h.agent_ap.connect(scoreboard_h.analysis_export);

  agent_h.agent_ap.connect(coverage_h.analysis_export);

  vsequencer_h.apb_sqr = agent_h.sequencer_h;
endfunction : connect_phase