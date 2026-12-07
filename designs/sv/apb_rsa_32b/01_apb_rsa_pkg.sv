package apb_rsa_pkg;

    // Fases do barramento APB
    typedef enum logic [1:0] {
        BUS_IDLE     = 2'd0,
        BUS_SETUP    = 2'd1,
        BUS_ACCESS_R = 2'd2,
        BUS_ACCESS_W = 2'd3
    } states_fsm_master;

    // Estados do sequenciador
    typedef enum logic [2:0] {
    IDLE      = 3'd0,
    LOAD_0    = 3'd1,   // carrega M
    GAP_0     = 3'd2,   // core_load = 0
    LOAD_1    = 3'd3,   // carrega E
    GAP_1     = 3'd4,   // core_load = 0
    LOAD_2    = 3'd5,   // carrega N
    WAIT_CORE = 3'd6,    // espera core_done ou core_error
    INVALID = 3'd7
    } states_fsm;

    // Índices dos registradores (paddr[4:2])
    localparam logic [2:0] CTRL   = 3'd0,
                           STATUS = 3'd1,
                           IER    = 3'd2,
                           MSG    = 3'd3,
                           EXP    = 3'd4,
                           MOD    = 3'd5,
                           RESULT = 3'd6,
                           ID     = 3'd7;

    // Valor fixo do registrador ID
    localparam logic [31:0] ID_VALUE = 32'h5253_0200;

endpackage
