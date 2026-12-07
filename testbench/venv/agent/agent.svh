
// Agent \
class agent #(type cfg = cfg_default)  extends uvm_agent;
`uvm_component_param_utils(agent #(cfg))

    sequencer #(cfg) sequencer_h;
    monitor #(cfg) monitor_h;
    driver #(cfg) driver_h;
    uvm_analysis_port #(seq_item #(cfg)) agent_ap;


extern function new(string name = "agent", uvm_component parent = null);
extern function void build_phase(uvm_phase phase);
extern function void connect_phase(uvm_phase phase);

endclass 

function agent::new(string name = "agent", uvm_component parent = null); // Construtor
    super.new(name,parent);
    agent_ap = new("agent_ap",this);
endfunction : new

function void agent::build_phase(uvm_phase phase); // Criando os arquivos que vão ser conectados
    
    super.build_phase(phase);
    monitor_h = monitor #(cfg)::type_id::create("monitor_h",this);
    
    if (get_is_active() == UVM_ACTIVE) begin
        sequencer_h = sequencer #(cfg)::type_id::create("sequencer_h",this);
        driver_h = driver #(cfg)::type_id::create("driver_h",this);
    end

endfunction : build_phase

function void agent::connect_phase(uvm_phase phase); // Conexões
    super.connect_phase(phase);
    monitor_h.ap.connect(agent_ap);
    if(get_is_active() == UVM_ACTIVE) begin    
        driver_h.seq_item_port.connect(sequencer_h.seq_item_export);
    end
endfunction : connect_phase