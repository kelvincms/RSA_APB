class scoreboard #(type cfg = cfg_default) extends uvm_scoreboard;
    `uvm_component_param_utils(scoreboard #(cfg))
    
    uvm_analysis_imp #(seq_item #(cfg),scoreboard #(cfg)) analysis_export;
    
    //virtual monitor #(cfg) monitor_h;
    bit [cfg::DATA_WIDTH-1:0] msg,exp,mod, expected_result; 

    int acertos = 0, erros = 0;
    
    extern function new (string name = "scoreboard",uvm_component parent = null);
    extern function void write(seq_item #(cfg) temp);
    extern function void report_phase(uvm_phase phase);

    extern function void answer_check(string operation, bit [31:0] expected, bit [31:0] got, string context_info = "");
    extern function bit [31:0] golden_mod_exp(bit [31:0] m, bit [31:0] e, bit [31:0] n);

endclass : scoreboard 

function scoreboard::new(string name = "scoreboard", uvm_component parent = null);
    super.new(name,parent);
    analysis_export = new("analysis_export",this);

endfunction : new

function void scoreboard::write(seq_item #(cfg) temp);
    case (temp.addr_s)
        MSG_ADDR: 
            begin
                if (temp.write_s && !temp.slv_error) begin
                    msg = temp.data_s;
                end
            end
            
        EXP_ADDR: 
            begin
                if (temp.write_s && !temp.slv_error) begin
                    exp = temp.data_s;
                end
            end
        
        MOD_ADDR: 
            begin
                if (temp.write_s && !temp.slv_error) begin
                    mod = temp.data_s;
                end
            end
        
        RESULT_ADDR:
            begin
                if (!temp.write_s) begin
                    answer_check("RESULT",expected_result,temp.data_s, $sformatf("(msg = 0x%0h,exp = 0x%0h,mod = 0x%0h)", msg, exp ,mod) 
                    );
                end
            end
            
        ID_ADDR: 
            begin
                 if (!temp.write_s) begin
                    answer_check("ID", 32'h5253_0200, temp.data_s);
                end
            end
            
        CTRL_ADDR: 
                 
      if (temp.write_s && !temp.slv_error && temp.data_s[0] && !temp.data_s[1]) begin
        if (mod != 0)
          expected_result = golden_mod_exp(msg, exp, mod);

      end
        
        STATUS_ADDR:; // Nada a monitorar do Addres por ser um registrador de controle? 

        default: ;
    endcase

endfunction : write
// Ground truth
function bit [31:0] scoreboard::golden_mod_exp(bit [31:0] m, bit [31:0] e, bit [31:0] n);
  
  bit [63:0] result = 1 % n;
  bit [63:0] base   = m % n;

  for (int i = 0; i < 32; i++) begin
    if (e[i]) result = (result * base) % n;
    base = (base * base) % n;
  end

  return result[31:0];

endfunction : golden_mod_exp

function void scoreboard::answer_check(string operation, bit [31:0] expected, bit [31:0] got, string context_info=""); // ="" faz com que fique opcional
    
if (expected == got) begin
    acertos++;
    `uvm_info(get_name(),
        $sformatf("Operation: %s | OK | expected: 0x%0h, got: 0x%0h %s",operation, expected, got, context_info),
        UVM_HIGH)
end else begin
    erros++;
    `uvm_error (get_name(),
    $sformatf("Operation: %s, expected: 0x%0h, got: 0x%0h %s", operation, expected, got, context_info));          
end

endfunction : answer_check

function void scoreboard::report_phase(uvm_phase phase);
  super.report_phase(phase);
  `uvm_info(get_name(),
    $sformatf("Resumo: %0d acertos, %0d erros", acertos, erros),
    UVM_LOW)
endfunction : report_phase
