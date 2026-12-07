class monitor #(type cfg = cfg_default) extends uvm_monitor;
    `uvm_component_param_utils(monitor #(cfg))
    
    // Analysis port, basicamente usada pra 'vistoriar' os resultados
    uvm_analysis_port #(seq_item #(cfg)) ap;

    virtual apb_if #(cfg::ADDR_WIDTH,cfg::DATA_WIDTH) vif_apb;

    extern function new (string name = "monitor",uvm_component parent = null);
    extern virtual function void build_phase(uvm_phase phase);
    extern virtual task run_phase(uvm_phase phase);

endclass : monitor 

function monitor::new(string name = "monitor",uvm_component parent = null);
    super.new(name,parent);
    ap = new("ap",this);
endfunction : new

function void monitor::build_phase(uvm_phase phase);

super.build_phase(phase);

if (!uvm_config_db #(virtual apb_if #(cfg::ADDR_WIDTH,cfg::DATA_WIDTH))::get(
    .cntxt(this),
    .inst_name(""),
    .field_name("apb_vif"),
    .value(vif_apb)
))
`uvm_fatal(get_name(), "apb_vif indefinido")

// if (!uvm_config_db #(rsa_vif)::get(
//     .cntxt(uvm_root::get()),
//     .inst_name("*"),
//     .field_name("rsa_vif"),
//     .value(vif_rsa)
// ))
// `uvm_fatal(get_name(), "rsa_vif indefinido")

endfunction : build_phase

task monitor::run_phase(uvm_phase phase);

seq_item #(cfg) current_item;

forever begin
    @(posedge vif_apb.pclk);

    if (vif_apb.psel && vif_apb.penable && vif_apb.pready) begin
        current_item = seq_item #(cfg)::type_id::create("item");
        current_item.addr_s = vif_apb.paddr;
        current_item.write_s = vif_apb.pwrite;
        current_item.data_s = vif_apb.pwrite ? vif_apb.pwdata : vif_apb.prdata;
        current_item.slv_error = vif_apb.pslverr;

        `uvm_info(
        get_name(),
        $sformatf("%s addr=0x%0h data=0x%0h err=%0b",
            current_item.write_s ? "WRITE" : "READ",
            current_item.addr_s, current_item.data_s, current_item.slv_error),
            UVM_HIGH)
        
        ap.write(current_item);
    end        
end 

endtask : run_phase