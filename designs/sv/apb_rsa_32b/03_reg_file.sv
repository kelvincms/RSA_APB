module reg_file
    import apb_rsa_pkg::*;
#(
    parameter int NUM_BITS = 32'd32,
    parameter int ADDR_REGISTER = 12'd12
)
 (

    // Inputs/outputs  do top
    input logic pclk, presetn, // Clk | Reset dos módulos 
    input logic psel,penable,pwrite, // Controle
    
    output logic pready,irq, pslverr, // sinais da FSM
    
    // Operandos / Reg
    input logic [(NUM_BITS-1):0] pwdata, // Data input 
    input logic [(ADDR_REGISTER-1):0] paddr, // Endereço Reg, subutilizado, só considera os bits de 4:2

    // input do core
    input logic [(NUM_BITS-1):0] core_result, // Resultado do RSA_CORE
    input logic core_done,core_error, // input_core -- Informação que recebe do rsa_core
     
    // output_core -
    output logic core_load,  
    output logic core_rst,
    output logic [(NUM_BITS-1):0] core_din,
    output logic [(NUM_BITS-1):0] prdata, // Dado de saída 

    // FSM input/output
    input states_fsm current_state,
    output logic [1:0] ctrl_pulse
    // Outputs do Regfile
);
 
    logic apb_wr;
    logic addr_valid;
    
    logic [2:0] selected_reg;
    
    logic [(NUM_BITS-1):0] CTRL_R,
                           STATUS_R,
                           IER_R,
                           MSG_R,
                           EXP_R,
                           MOD_R,
                           RESULT_R,
                           ID_R;
    
states_fsm_master STATE_MASTER;

logic [1:0] rst_synchronizer;

// assign prdata = RESULT_R; // Encaminhando a saída com o valor do registrador de resultado

assign apb_wr = (STATE_MASTER == BUS_ACCESS_W) && !pslverr; // Essencialmente verificando se é uma escrita e não ocorreu nenhum erro
assign selected_reg = paddr[4:2]; // Registrador atual

// Enderecos validos: 0x000 a 0x01C. Bits altos diferentes de zero = faixa reservada
assign addr_valid = (paddr[11:5] == '0);


assign pready = 1'b1; // Pready sempre em 1

assign irq = (STATUS_R[1] && IER_R[0])    // DONE  && DONE_IE
          || (STATUS_R[2] && IER_R[1]);   // ERROR && ERR_IE

assign core_rst = !rst_synchronizer[1] || CTRL_R[1];
assign ctrl_pulse = CTRL_R[1:0];

// Forçado a sincronizar por conta de metainstabilidade
always_ff @( posedge pclk or negedge presetn ) begin : RESET_SYNC
    if (!presetn) begin
        rst_synchronizer <= 2'b00;        
    end else begin
        rst_synchronizer <= {rst_synchronizer[0], 1'b1};
    end
end

always_ff @(posedge pclk or negedge presetn) begin : INPUT_APB
    if (!presetn) begin       
    CTRL_R [(NUM_BITS-1):0] <= 32'd0;
    IER_R [(NUM_BITS-1):0] <= 32'd0;
    MSG_R <= 32'd0;
    EXP_R <= 32'd0;
    MOD_R <= 32'd0;
    ID_R <= ID_VALUE;
    RESULT_R <= 32'd0;
    end else begin

    if (apb_wr && selected_reg == CTRL) begin
            CTRL: CTRL_R <= {30'd0, pwdata[1:0]}; 
    end else begin
            CTRL_R <= 32'd0;   
    end
 
    if (apb_wr) begin
    case (selected_reg)
        IER: IER_R <= {30'd0, pwdata[1:0]};
        MSG: MSG_R <= pwdata;
        EXP: EXP_R <= pwdata;
        MOD: MOD_R <= pwdata;
        ID:  ID_R <= ID_VALUE;
        default: ;
    endcase
    end
    if (core_done) begin
        RESULT_R <= core_result;
    end
    end
end

// Não sei se isso aqui deveria estar neste arquivo visto que remete um pouco ao controle
always_ff @(posedge pclk or negedge presetn) begin : STATUS_REG
    if (!presetn) begin
        STATUS_R <= 32'h0000_0000;
    end else if (CTRL_R[1]) begin   // SRST limpa STATUS
        STATUS_R <= 32'h0000_0000;
    end else begin
        STATUS_R[31:3] <= '0;

        // BUSY:
        if (CTRL_R[0]) begin                  
            STATUS_R[0] <= 1'b1; // Ocupado
        end else if (core_done || core_error) begin 
        STATUS_R[0] <= 1'b0; // Livre
        end   

        // DONE: 
        if (core_done)
            STATUS_R[1] <= 1'b1; // Avisar que acabou 
        else if (CTRL_R[0] || (apb_wr && selected_reg == STATUS && pwdata[1]))
            STATUS_R[1] <= 1'b0;

        // ERROR: mesma lógica com core_error e bit 2
        if (core_error)  
            STATUS_R[2] <= 1'b1;
        else if (CTRL_R[0] || (apb_wr && selected_reg == STATUS && pwdata[2]))
            STATUS_R[2] <= 1'b0;
    end
end

always_comb begin : CURRENT_STATE_MASTER
        STATE_MASTER = BUS_IDLE; 
    if (psel) begin
    if (penable == 0) begin
      STATE_MASTER = BUS_SETUP;
    end
    if (penable == 1) begin
       STATE_MASTER = BUS_ACCESS_R;
       if (pwrite) begin
        STATE_MASTER = BUS_ACCESS_W;
       end 
    end
    end
end

// Não sei se isso aqui deveria estar no caminho de dados mesmo
always_comb begin : SLV_ERR_LOGIC
   logic is_busy;
   is_busy = STATUS_R[0];
   pslverr = 1'b0;
    if (STATE_MASTER == BUS_ACCESS_W) begin   
    case (selected_reg)
        ID, RESULT: pslverr = 1'b1; // Não é permitida leitura
        MSG,EXP,MOD: pslverr = is_busy; // Não é pra fazer escrita com core ocupado
        CTRL: pslverr = is_busy && pwdata[0] && !pwdata[1]; // Essencialmente apitar erro se o usuário tentar inicializar outra operação enquanto o core tá
                default: pslverr = 1'b0;
    endcase
    if (!addr_valid)
        pslverr = 1'b1;   // acesso a endereco reservado
end
end

always_comb begin : RESULT_R_LOGIC
    prdata = 32'h0000_0000;
    if (STATE_MASTER == BUS_ACCESS_R) begin // Só demonstra o output se estiver em estado de BUS_ACESS_R 
    case (selected_reg)
        CTRL:    prdata = 32'h0000_0000;  
        STATUS:  prdata = STATUS_R;
        IER:     prdata = IER_R;
        MSG:     prdata = MSG_R;
        EXP:     prdata = EXP_R;
        MOD:     prdata = MOD_R;
        RESULT:  prdata = RESULT_R;
        ID:      prdata = ID_R;
        default: prdata = 32'h0000_0000;
    endcase
    end
end

always_comb begin : FSM_CURRENT_STATE
    core_load = 1'b0;
    core_din = 32'd0;
    case (current_state)
        LOAD_0 : // Load MSG
        begin
            
        core_load = 1'b1; 
        core_din = MSG_R;
        end
        LOAD_1 : // Load EXP_R
        begin
        core_load = 1'b1; 
        core_din = EXP_R;
        
        end
        LOAD_2 : // Load MOD_R
        begin
        
        core_load = 1'b1;
        core_din = MOD_R;     
        
        end
    default : begin 
        core_load = 1'b0;
        core_din = 32'd0;
        end
   endcase

end

endmodule
