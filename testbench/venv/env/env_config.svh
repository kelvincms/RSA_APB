class env_config #(type cfg = cfg_default) extends uvm_object;
    `uvm_object_param_utils(env_config #(cfg))

    //Instantiation
    bit has_scoreboard = 1; 
    //Quando for instanciar a config para o ambiente vai dizer se tem scoreboard ou n, essencialmente

    //Methods
    
    extern function new(string name= "env_config");
    
endclass : env_config //env extends uvm_env

function env_config::new(string name = "env_config");
    super.new(name); 
endfunction : new