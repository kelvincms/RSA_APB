
module fsm_reg_file 
    import apb_rsa_pkg::*;
#(

    parameter int NUM_BITS = 32'd12,
    parameter int ADDR_REGISTER = 12'd12
)
 (    
    input logic pclk, presetn, // Clk | Reset dos módulos     
    // input logic psel,penable,pwrite, // Controle

    input logic core_done,core_error, // input_core -- Informação que recebe do rsa_core
    
    // output logic pready,irq, pslverr, // sinais da FSM
    
    // output logic core_load, // output_core - 
    input logic [1:0] ctrl_pulse ,

    output states_fsm current_state

);

states_fsm next_state; 

always_ff @(posedge pclk or negedge presetn) begin : FSM_LOOP
    if (!presetn) begin
        current_state <= IDLE;
    end else if (ctrl_pulse[1]) begin   // Synchronous RESET
        current_state <= IDLE;
    end else
        current_state <= next_state;
end

always_comb begin : FSM_NEXT_STATE
   next_state = current_state;
   case (current_state)
    IDLE : 
    begin
        if (ctrl_pulse[0]) begin
            next_state = LOAD_0;
        end else 
            next_state = IDLE;
    end 
    LOAD_0 : next_state = GAP_0;
    GAP_0 : next_state = LOAD_1;
    LOAD_1 : next_state = GAP_1;
    GAP_1 : next_state = LOAD_2;
    LOAD_2 : next_state = WAIT_CORE;
    WAIT_CORE : if (core_done || core_error)begin next_state = IDLE; end
    default : next_state = IDLE;

   endcase 
end

endmodule
