// ============================================================
// 07_tb_top_apb_rsa.sv
// Testbench autoverificável do RSA_APB (top_apb_rsa)
//
// Cenários:
//   T1 - valores de reset e registrador ID
//   T2 - escrita/leitura de IER, MSG, EXP, MOD e leitura de CTRL
//   T3 - operação completa por polling (+ valores de 32 bits)
//   T4 - operação completa com irq (DONE_IE) e limpeza W1C
//   T5 - erro com n = 0 (ERROR, irq com ERR_IE, RESULT preservado)
//   T6 - operação válida logo após um erro
//   T7 - condições de PSLVERR
//   T8 - SRST no meio de uma operação (e SRST+START juntos)
//   T9 - (opcional, +LONG) decifração com expoente grande
//   T10 - expoentes 0 e 1 (CASE0/CASE1 do core) e toggle do RESULT
//
// Obs.: o rsa_core decrementa o expoente de 1 em 1, então a
// latência cresce linearmente com e (~200 ciclos por unidade).
// Por isso os testes usam expoentes pequenos; o caso com
// e = 2753 (~550 mil ciclos) só roda com o plusarg +LONG.
// ============================================================
`timescale 1ns/1ns

module tb_top_apb_rsa;

    // ---------------- Endereços (offsets em bytes) ----------------
    localparam logic [11:0] A_CTRL   = 12'h000,
                            A_STATUS = 12'h004,
                            A_IER    = 12'h008,
                            A_MSG    = 12'h00C,
                            A_EXP    = 12'h010,
                            A_MOD    = 12'h014,
                            A_RESULT = 12'h018,
                            A_ID     = 12'h01C;

    // Valores esperados do STATUS (ERROR, DONE, BUSY)
    localparam logic [31:0] ST_IDLE  = 32'h0,
                            ST_BUSY  = 32'h1,
                            ST_DONE  = 32'h2,
                            ST_ERROR = 32'h4;

    // Limite de polls do STATUS antes de declarar timeout
    localparam int MAX_POLLS = 2_000_000;

    // ---------------- Sinais do DUT ----------------
    logic        pclk, presetn;
    logic        psel, penable, pwrite;
    logic [11:0] paddr;
    logic [31:0] pwdata, prdata;
    logic        pready, pslverr, irq;

    int checks = 0;
    int errors = 0;

    top_apb_rsa dut (.*);

    // ---------------- Clock (período de 10 unidades) ----------------
    initial pclk = 1'b0;
    always #5 pclk = ~pclk;

    // ---------------- Watchdog global ----------------
    initial begin
        #20_000_000;                     // 20 ms: cobre o +LONG com folga
        $display("[FATAL] Timeout global da simulação");
        $finish;
    end

    // ============================================================
    // Modelo de referência: C = M^e mod n (exponenciação rápida)
    // ============================================================
    function automatic logic [31:0] modexp(input logic [31:0] m,
                                           input logic [31:0] e,
                                           input logic [31:0] n);
        logic [63:0] r, b;
        logic [31:0] k;
        r = 64'd1 % n;
        b = {32'd0, m} % n;
        k = e;
        while (k != 0) begin
            if (k[0]) r = (r * b) % n;
            b = (b * b) % n;
            k = k >> 1;
        end
        return r[31:0];
    endfunction

    // ============================================================
    // Verificação genérica
    // ============================================================
    task automatic check(input string what,
                         input logic [31:0] got,
                         input logic [31:0] exp);
        checks++;
        if (got !== exp) begin
            errors++;
            $display("[FAIL] %s: obtido 0x%08h, esperado 0x%08h (t=%0t)",
                     what, got, exp, $time);
        end else begin
            $display("[ OK ] %s = 0x%08h", what, got);
        end
    endtask

    // ============================================================
    // Transações APB (setup + access, sem wait states)
    // Os sinais são dirigidos na borda de DESCIDA, meio ciclo antes
    // da borda de subida em que o DUT os amostra. Isso evita corrida
    // entre o testbench e o DUT em qualquer simulador. As respostas
    // (PREADY, PSLVERR, PRDATA) são lidas durante o access, antes da
    // borda de subida que encerra a transferência.
    // ============================================================
    task automatic apb_write(input  logic [11:0] addr,
                             input  logic [31:0] data,
                             output logic        err);
        @(negedge pclk);                 // SETUP (amostrado na próxima subida)
        psel    = 1'b1;
        penable = 1'b0;
        pwrite  = 1'b1;
        paddr   = addr;
        pwdata  = data;
        @(negedge pclk);                 // ACCESS
        penable = 1'b1;
        #1;                              // deixa a lógica combinacional assentar
        if (pready !== 1'b1) begin
            errors++;
            $display("[FAIL] PREADY != 1 no access (t=%0t)", $time);
        end
        err = pslverr;
        @(negedge pclk);                 // a subida anterior encerrou a transferência
        psel    = 1'b0;
        penable = 1'b0;
        pwrite  = 1'b0;
    endtask

    task automatic apb_read(input  logic [11:0] addr,
                            output logic [31:0] data,
                            output logic        err);
        @(negedge pclk);                 // SETUP (amostrado na próxima subida)
        psel    = 1'b1;
        penable = 1'b0;
        pwrite  = 1'b0;
        paddr   = addr;
        @(negedge pclk);                 // ACCESS
        penable = 1'b1;
        #1;                              // deixa a lógica combinacional assentar
        if (pready !== 1'b1) begin
            errors++;
            $display("[FAIL] PREADY != 1 no access (t=%0t)", $time);
        end
        data = prdata;
        err  = pslverr;
        @(negedge pclk);                 // a subida anterior encerrou a transferência
        psel    = 1'b0;
        penable = 1'b0;
    endtask

    // Escrita com verificação do PSLVERR esperado
    task automatic write_reg(input string       name,
                             input logic [11:0] addr,
                             input logic [31:0] data,
                             input logic        exp_err);
        logic err;
        apb_write(addr, data, err);
        checks++;
        if (err !== exp_err) begin
            errors++;
            $display("[FAIL] escrita em %s (0x%08h): PSLVERR=%b, esperado %b (t=%0t)",
                     name, data, err, exp_err, $time);
        end else begin
            $display("[ OK ] escrita em %s (0x%08h), PSLVERR=%b",
                     name, data, err);
        end
    endtask

    // Leitura (leituras nunca podem gerar PSLVERR)
    task automatic read_reg(input  logic [11:0] addr,
                            output logic [31:0] data);
        logic err;
        apb_read(addr, data, err);
        if (err !== 1'b0) begin
            errors++;
            $display("[FAIL] PSLVERR em leitura do endereço 0x%03h (t=%0t)",
                     addr, $time);
        end
    endtask

    // Carrega os operandos e escreve START
    task automatic start_op(input logic [31:0] m,
                            input logic [31:0] e,
                            input logic [31:0] n);
        write_reg("MSG",         A_MSG,  m,     1'b0);
        write_reg("EXP",         A_EXP,  e,     1'b0);
        write_reg("MOD",         A_MOD,  n,     1'b0);
        write_reg("CTRL(START)", A_CTRL, 32'h1, 1'b0);
    endtask

    // Faz polling do STATUS até BUSY cair
    task automatic wait_core(output logic [31:0] status);
        int polls;
        polls = 0;
        do begin
            read_reg(A_STATUS, status);
            polls++;
        end while (status[0] && polls < MAX_POLLS);
        if (status[0]) begin
            errors++;
            $display("[FAIL] timeout esperando BUSY cair (t=%0t)", $time);
        end
    endtask

    // Espera o irq subir, com limite de ciclos
    task automatic wait_irq(input int max_cycles);
        int cyc;
        cyc = 0;
        while (!irq && cyc < max_cycles) begin
            @(posedge pclk);
            cyc++;
        end
    endtask

    // ============================================================
    // Sequência de testes
    // ============================================================
    initial begin
        logic [31:0] rd, st, exp_c, res_before;

        psel    = 1'b0;
        penable = 1'b0;
        pwrite  = 1'b0;
        paddr   = '0;
        pwdata  = '0;

        // Reset: o clock precisa rodar com PRESETn em 0 para o
        // rsa_core (reset síncrono) sair do estado X.
        presetn = 1'b0;
        repeat (5) @(posedge pclk);
        @(negedge pclk) presetn = 1'b1;
        repeat (5) @(posedge pclk);
        @(negedge pclk) presetn = 1'b0;
        repeat (5) @(posedge pclk);
        @(negedge pclk) presetn = 1'b1;
        repeat (5) @(posedge pclk);

        // Sanidade do próprio modelo de referência
        check("modelo: 65^17 mod 3233",  modexp(65, 17, 3233),  32'd2790);
        check("modelo: 4^13 mod 497",    modexp(4, 13, 497),    32'd445);

        // ------------------------------------------------------
        $display("\n=== T1: valores de reset e ID ===");
        read_reg(A_ID,     rd); check("ID",                rd, 32'h5253_0200);
        read_reg(A_STATUS, rd); check("STATUS após reset", rd, ST_IDLE);
        read_reg(A_IER,    rd); check("IER após reset",    rd, 32'h0);
        read_reg(A_RESULT, rd); check("RESULT após reset", rd, 32'h0);
        check("irq após reset", {31'd0, irq}, 32'h0);

        // ------------------------------------------------------
        $display("\n=== T2: escrita e leitura dos registradores ===");
        write_reg("IER", A_IER, 32'hFFFF_FFFF, 1'b0);
        read_reg(A_IER, rd); check("IER (bits reservados em 0)", rd, 32'h3);
        write_reg("IER", A_IER, 32'h0, 1'b0);

        write_reg("MSG", A_MSG, 32'hDEAD_BEEF, 1'b0);
        read_reg(A_MSG, rd); check("MSG", rd, 32'hDEAD_BEEF);
        write_reg("EXP", A_EXP, 32'h1234_5678, 1'b0);
        read_reg(A_EXP, rd); check("EXP", rd, 32'h1234_5678);
        write_reg("MOD", A_MOD, 32'hCAFE_BABE, 1'b0);
        read_reg(A_MOD, rd); check("MOD", rd, 32'hCAFE_BABE);

        write_reg("CTRL (nenhum bit)", A_CTRL, 32'h0, 1'b0);
        read_reg(A_CTRL, rd); check("CTRL lido (WO)", rd, 32'h0);
        read_reg(A_STATUS, rd); check("STATUS sem START", rd, ST_IDLE);

        // ------------------------------------------------------
        $display("\n=== T3: operação completa por polling ===");
        exp_c = modexp(65, 17, 3233);
        start_op(65, 17, 3233);
        wait_core(st);
        check("STATUS ao terminar", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT 65^17 mod 3233", rd, exp_c);
        check("irq com IER = 0", {31'd0, irq}, 32'h0);

        write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);
        read_reg(A_STATUS, rd); check("STATUS após W1C", rd, ST_IDLE);

        $display("--- T3b: valores de 32 bits ---");
        exp_c = modexp(32'h1234_5678, 5, 32'hFFFF_FFFB);
        start_op(32'h1234_5678, 5, 32'hFFFF_FFFB);
        wait_core(st);
        check("STATUS ao terminar", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT 0x12345678^5 mod 0xFFFFFFFB", rd, exp_c);
        write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);

        // ------------------------------------------------------
        $display("\n=== T4: operação com irq (DONE_IE) ===");
        write_reg("IER (DONE_IE)", A_IER, 32'h1, 1'b0);
        check("irq antes da operação", {31'd0, irq}, 32'h0);

        exp_c = modexp(2790, 17, 3233);
        start_op(2790, 17, 3233);
        wait_irq(100_000);
        check("irq ao terminar", {31'd0, irq}, 32'h1);
        read_reg(A_STATUS, rd); check("STATUS ao terminar", rd, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT 2790^17 mod 3233", rd, exp_c);

        write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);
        @(negedge pclk);
        check("irq após W1C", {31'd0, irq}, 32'h0);

        // ------------------------------------------------------
        $display("\n=== T5: erro com n = 0 ===");
        read_reg(A_RESULT, res_before);
        write_reg("IER (ERR_IE)", A_IER, 32'h2, 1'b0);
        start_op(5, 3, 0);
        wait_core(st);
        check("STATUS com erro (só ERROR)", st, ST_ERROR);
        check("irq com ERR_IE", {31'd0, irq}, 32'h1);
        read_reg(A_RESULT, rd); check("RESULT preservado após erro", rd, res_before);

        write_reg("STATUS (W1C ERROR)", A_STATUS, 32'h4, 1'b0);
        read_reg(A_STATUS, rd); check("STATUS após W1C", rd, ST_IDLE);
        @(negedge pclk);
        check("irq após W1C", {31'd0, irq}, 32'h0);

        // ------------------------------------------------------
        $display("\n=== T6: operação válida logo após um erro ===");
        exp_c = modexp(4, 13, 497);
        start_op(4, 13, 497);
        wait_core(st);
        check("STATUS ao terminar", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT 4^13 mod 497", rd, exp_c);
        write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);
        write_reg("IER", A_IER, 32'h0, 1'b0);

        // ------------------------------------------------------
        $display("\n=== T7: condições de PSLVERR ===");
        read_reg(A_RESULT, res_before);
        write_reg("RESULT (RO)", A_RESULT, 32'h1111_1111, 1'b1);
        read_reg(A_RESULT, rd); check("RESULT inalterado", rd, res_before);
        write_reg("ID (RO)", A_ID, 32'h2222_2222, 1'b1);
        read_reg(A_ID, rd); check("ID inalterado", rd, 32'h5253_0200);

        $display("--- com o core ocupado ---");
        exp_c = modexp(2790, 17, 3233);             // ~3,4 mil ciclos ocupado
        start_op(2790, 17, 3233);
        read_reg(A_STATUS, rd); check("STATUS ocupado", rd, ST_BUSY);

        write_reg("MSG (busy)",         A_MSG,    32'h3333_3333, 1'b1);
        write_reg("EXP (busy)",         A_EXP,    32'h4444_4444, 1'b1);
        write_reg("MOD (busy)",         A_MOD,    32'h5555_5555, 1'b1);
        write_reg("CTRL START (busy)",  A_CTRL,   32'h1,         1'b1);
        write_reg("IER (busy)",         A_IER,    32'h0,         1'b0);
        write_reg("STATUS W1C (busy)",  A_STATUS, 32'h6,         1'b0);
        read_reg(A_MSG, rd); check("MSG inalterado", rd, 32'd2790);
        read_reg(A_EXP, rd); check("EXP inalterado", rd, 32'd17);
        read_reg(A_MOD, rd); check("MOD inalterado", rd, 32'd3233);
        read_reg(A_STATUS, rd); check("STATUS continua ocupado", rd, ST_BUSY);

        wait_core(st);
        check("STATUS ao terminar", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT não foi perturbado", rd, exp_c);
        write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);

        // ------------------------------------------------------
        $display("\n=== T8: SRST no meio de uma operação ===");
        read_reg(A_RESULT, res_before);
        start_op(2790, 17, 3233);
        read_reg(A_STATUS, rd); check("STATUS ocupado", rd, ST_BUSY);
        write_reg("CTRL SRST (busy)", A_CTRL, 32'h2, 1'b0);
        read_reg(A_STATUS, rd); check("STATUS após SRST", rd, ST_IDLE);
        repeat (2000) @(posedge pclk);
        read_reg(A_STATUS, rd); check("sem DONE espúrio após SRST", rd, ST_IDLE);
        read_reg(A_RESULT, rd); check("RESULT preservado pelo SRST", rd, res_before);
        read_reg(A_MSG, rd);    check("MSG preservado pelo SRST", rd, 32'd2790);

        $display("--- SRST + START juntos com o core ocupado ---");
        start_op(2790, 17, 3233);
        write_reg("CTRL SRST+START (busy)", A_CTRL, 32'h3, 1'b0);
        read_reg(A_STATUS, rd); check("STATUS (SRST vence, START ignorado)", rd, ST_IDLE);
        repeat (2000) @(posedge pclk);
        read_reg(A_STATUS, rd); check("sem operação iniciada", rd, ST_IDLE);

        $display("--- operação nova depois do SRST ---");
        exp_c = modexp(65, 17, 3233);
        start_op(65, 17, 3233);
        wait_core(st);
        check("STATUS ao terminar", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT 65^17 mod 3233", rd, exp_c);

        // ------------------------------------------------------
        $display("\n=== T10: expoentes 0 e 1 + toggle de todos os bits do RESULT ===");
        write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);

        // e = 0: M^0 mod n = 1 (estado CASE0 do core)
        start_op(32'h1234_5678, 0, 3233);
        wait_core(st);
        check("STATUS ao terminar (e=0)", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT M^0 mod n", rd, 32'd1);

        // e = 1 e n = 0xFFFFFFFF: RESULT = M (estado CASE1 do core).
        // A sequência AAAA -> 5555 -> 0000 faz cada bit subir e descer.
        start_op(32'hAAAA_AAAA, 1, 32'hFFFF_FFFF);
        wait_core(st);
        check("STATUS ao terminar (e=1)", st, ST_DONE);
        read_reg(A_RESULT, rd); check("RESULT 0xAAAAAAAA^1", rd, 32'hAAAA_AAAA);

        start_op(32'h5555_5555, 1, 32'hFFFF_FFFF);
        wait_core(st);
        read_reg(A_RESULT, rd); check("RESULT 0x55555555^1", rd, 32'h5555_5555);

        start_op(32'h0000_0000, 1, 32'hFFFF_FFFF);
        wait_core(st);
        read_reg(A_RESULT, rd); check("RESULT 0^1", rd, 32'h0000_0000);

        // ------------------------------------------------------
        if ($test$plusargs("LONG")) begin
            $display("\n=== T9: decifração com expoente grande (+LONG) ===");
            write_reg("STATUS (W1C DONE)", A_STATUS, 32'h2, 1'b0);
            exp_c = modexp(2790, 2753, 3233);       // decifra: volta a 65
            start_op(2790, 2753, 3233);
            wait_core(st);
            check("STATUS ao terminar", st, ST_DONE);
            read_reg(A_RESULT, rd); check("RESULT 2790^2753 mod 3233 (= 65)", rd, exp_c);
        end

        // ------------------------------------------------------
        $display("\n==============================================");
        if (errors == 0)
            $display("  PASSOU: %0d verificações, 0 falhas", checks);
        else
            $display("  FALHOU: %0d verificações, %0d falhas", checks, errors);
        $display("==============================================\n");
        $finish;
    end

endmodule