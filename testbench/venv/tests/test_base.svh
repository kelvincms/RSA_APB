class test_base extends uvm_test;
    `uvm_component_utils (test_base)

    typedef cfg_rsa cfg;

    env #(cfg) env_h;
    env_config #(cfg) env_config_h;
    vseq_base #(cfg) vseqbase_h;

    extern function new(string name="test_base", uvm_component parent = null);
    extern virtual function void build_phase(uvm_phase phase); // Virtual
    extern virtual task run_phase(uvm_phase phase); // Virtual 

endclass : test_base

function test_base::new(string name = "test_base", uvm_component parent = null);
    super.new(name,parent);
    
    if (uvm_report_enabled(UVM_HIGH)) begin
        uvm_top.print_topology();   // a árvore de componentes, igual ao mapa que desenhamos
        factory.print();            // classes registradas e overrides ativos
    end
endfunction : new

function void test_base::build_phase(uvm_phase phase);
    
    super.build_phase(phase);
 
    env_config_h = env_config #(cfg)::type_id::create("env_config_h"); // Object , porém é instnaciado na build_phase junto com os demais components
    
    env_config_h.has_scoreboard = 1'b1; // Avisando que tem score_board
    
    uvm_config_db #(env_config #(cfg))::set(
            .cntxt(this),
            .inst_name("env_h"), // Quem pode ver
            .field_name("env_config"), // Nome do 'diretório' que vai ser referente a esse arquivo (algo similar a $HOME/env_h/env_config)
            .value(env_config_h) // De qual variável ele tá tirando esse valor
    );

    env_h = env #(cfg)::type_id::create("env_h",this); // Component

endfunction : build_phase

task test_base::run_phase(uvm_phase phase);
    super.run_phase(phase);
    vseqbase_h = vseq_base #(cfg)::type_id::create("vseqbase_h"); // Object    
    phase.raise_objection(this);
    vseqbase_h.start(env_h.vsequencer_h);
    phase.drop_objection(this); 
endtask : run_phase
