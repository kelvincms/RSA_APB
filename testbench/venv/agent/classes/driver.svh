
class driver #(type cfg = cfg_default) extends uvm_driver #(seq_item #(cfg));
    `uvm_component_param_utils (driver #(cfg))

    virtual apb_if #(cfg::ADDR_WIDTH,cfg::DATA_WIDTH) vif_apb; // Interface pra se comunicar com o DUT

    extern function new (string name = "driver",uvm_component parent = null);
    extern function void build_phase(uvm_phase phase);
    extern task run_phase(uvm_phase phase);


endclass : driver //driver extends uvm_driver

function driver::new(string name = "driver",uvm_component parent = null);
    super.new(name,parent);
endfunction : new

function void driver::build_phase(uvm_phase phase);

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


task driver::run_phase(uvm_phase phase);

    localparam time DRIVE_SKEW = 0.3ns;

    vif_apb.psel<=1'b0;
    vif_apb.penable<=1'b0;
    wait (vif_apb.presetn === 1'b1);

    forever begin

        seq_item_port.get_next_item(req);

        // Fase de setup
        @(posedge vif_apb.pclk);
        #DRIVE_SKEW;
        vif_apb.psel    <= 1'b1;
        vif_apb.penable <= 1'b0;
        vif_apb.paddr   <= req.addr_s;
        vif_apb.pwrite  <= req.write_s;

        if (req.write_s) begin
            vif_apb.pwdata <= req.data_s;
        end

        // Fase de acesso
        @(posedge vif_apb.pclk);
        #DRIVE_SKEW;
        vif_apb.penable <= 1'b1;

        // Fim da transferência: prdata, pready e pslverr são amostrados na borda,
        // antes do atraso (o DUV só muda as saídas depois do clock-to-Q)
        do
            @(posedge vif_apb.pclk);
        while (!vif_apb.pready);

        if (!req.write_s) begin
            req.data_s = vif_apb.prdata;
        end

        req.slv_error = vif_apb.pslverr;

        #DRIVE_SKEW;
        vif_apb.psel    <= 1'b0;
        vif_apb.penable <= 1'b0;

        seq_item_port.item_done();

end

endtask : run_phase
