`timescale 1ns/1ps

// Testbench do RSA_APB (top_apb_rsa): mestre APB simples e modelo de referencia.
// O SDF entra pelo xrun (scripts/xrun_rsa_apb.sh e scripts/sdf_rsa_*.cmd).
// Defines:
//   USE_NETLIST  liga as portas de scan, que so existem no netlist depois do DFT
//   INICIA_SCAN  (com USE_NETLIST) zera todos os flops pela cadeia de scan antes do reset
//   DUMP_VCD     grava o VCD so durante uma cifragem completa (lab de potencia),
//                no caminho dado por +VCD_FILE=<arquivo> (padrao: top_apb_rsa_tb.vcd)
module top_apb_rsa_tb;

    parameter real CLK_PERIOD = 10.0;   // ns, igual ao create_clock do SDC

    localparam logic [11:0] A_CTRL = 12'h000, A_STATUS = 12'h004, A_IER = 12'h008,
                            A_MSG = 12'h00C, A_EXP = 12'h010, A_MOD = 12'h014,
                            A_RESULT = 12'h018, A_ID = 12'h01C;

    logic pclk, presetn, psel, penable, pwrite;
    logic [11:0] paddr;
    logic [31:0] pwdata, prdata;
    logic pready, pslverr, irq;
    logic slverr_seen;
    logic scan_en = 0, scanin = 0;
    int erros = 0, ok = 0;

    top_apb_rsa uut (
        .pclk(pclk), .presetn(presetn), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(prdata),
        .pready(pready), .pslverr(pslverr), .irq(irq)
`ifdef USE_NETLIST
        , .scan_en(scan_en), .scanin(scanin), .scanout()
`endif
    );

    initial begin
        pclk = 0;
        forever #(CLK_PERIOD / 2) pclk = ~pclk;
    end

    // ------------------------------------------------------------ mestre APB
    // Os sinais mudam na borda de descida e sao amostrados na de subida.
    task automatic apb_write(input logic [11:0] a, input logic [31:0] d);
        @(negedge pclk); psel = 1; penable = 0; pwrite = 1; paddr = a; pwdata = d;
        @(negedge pclk); penable = 1;
        @(posedge pclk); slverr_seen = pslverr;
        @(negedge pclk); psel = 0; penable = 0; pwrite = 0;
    endtask

    task automatic apb_read(input logic [11:0] a, output logic [31:0] d);
        @(negedge pclk); psel = 1; penable = 0; pwrite = 0; paddr = a;
        @(negedge pclk); penable = 1;
        @(posedge pclk); d = prdata; slverr_seen = pslverr;
        @(negedge pclk); psel = 0; penable = 0;
    endtask

    // ------------------------------------------------------------ referencia
    function automatic logic [31:0] modexp(input logic [31:0] m, e, n);
        logic [63:0] r, b;
        r = 64'd1 % n;
        b = m % n;
        for (int i = 0; i < 32; i++) begin
            if (e[i]) r = (r * b) % n;
            b = (b * b) % n;
        end
        return r[31:0];
    endfunction

    function automatic void confere(string nome, logic [31:0] obtido, esperado);
        if (obtido === esperado) ok++;
        else begin
            erros++;
            $display("ERRO   %s: obtido %h, esperado %h", nome, obtido, esperado);
        end
    endfunction

    // ------------------------------------------------------------ operacao
    // Escreve os operandos, dispara START e espera a interrupcao.
    task automatic cifra(input logic [31:0] m, e, n, input bit espera_erro = 0);
        logic [31:0] st, res, ant;
        time t0;
        apb_read(A_RESULT, ant);
        apb_write(A_MSG, m);
        apb_write(A_EXP, e);
        apb_write(A_MOD, n);
        t0 = $time;
        apb_write(A_CTRL, 32'h1);
        @(posedge irq);
        apb_read(A_STATUS, st);
        apb_read(A_RESULT, res);
        if (espera_erro) begin
            confere($sformatf("STATUS (n=0)"), st, 32'h4);
            confere("RESULT preservado com n=0", res, ant);
        end else begin
            confere("STATUS", st, 32'h2);
            confere($sformatf("%0d^%0d mod %0d", m, e, n), res, modexp(m, e, n));
        end
        $display("       M=%h e=%h n=%h -> C=%h  (%0d ciclos)", m, e, n, res, ($time - t0) / CLK_PERIOD);
        apb_write(A_STATUS, 32'h6);  // W1C de DONE e ERROR
        apb_read(A_STATUS, st);
        confere("STATUS apos W1C", st, 32'h0);
    endtask

    // ------------------------------------------------------------ estimulos
    logic [31:0] d;
    string vcd_file;
    initial begin
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        presetn = 0;
`ifdef INICIA_SCAN
        // Os registradores de dados do rsa_core nao tem reset. No RTL isso nao importa,
        // mas no netlist o X de um flop sem reset pode nunca sair (pessimismo de X da
        // logica sintetizada). Deslocar zeros pela cadeia de scan inicializa todos os flops.
        @(negedge pclk) scan_en = 1;
        repeat (1000) @(posedge pclk);
        @(negedge pclk) scan_en = 0;
`endif
        repeat (4) @(posedge pclk);
        @(negedge pclk) presetn = 1;
        repeat (4) @(posedge pclk);

        apb_read(A_ID, d);
        confere("ID", d, 32'h5253_0200);
        apb_write(A_ID, 32'hFFFF_FFFF);
        confere("PSLVERR ao escrever ID", slverr_seen, 1);
        apb_write(A_IER, 32'h3);
        apb_read(A_IER, d);
        confere("IER", d, 32'h3);

        // O rsa_core multiplica M por ele mesmo e vezes: a latencia cresce com o
        // expoente (cerca de 190 ciclos por unidade de e). Por isso os expoentes sao pequenos.
        cifra(32'd65, 32'd17, 32'd3233);           // exemplo classico: C = 2790
        cifra(32'd123456, 32'd0, 32'd1000003);     // e = 0
        cifra(32'd123456, 32'd1, 32'd1000003);     // e = 1
        cifra(32'd5, 32'd7, 32'd0, 1);             // n = 0: erro
`ifdef DUMP_VCD
        if (!$value$plusargs("VCD_FILE=%s", vcd_file)) vcd_file = "top_apb_rsa_tb.vcd";
        $dumpfile(vcd_file);
        $dumpvars(0, top_apb_rsa_tb.uut);
`endif
        cifra(32'h1234_5678, 32'd17, 32'hF123_4567);  // operandos de 32 bits
`ifdef DUMP_VCD
        $dumpoff;
`endif
        repeat (3) cifra($urandom & 32'h7FFF_FFFF, 2 + ($urandom % 30), $urandom | 32'h8000_0001);

        $display("RESULTADO: %0d verificacoes ok, %0d erros", ok, erros);
        if (erros == 0) $display("TESTE PASSOU");
        else $display("TESTE FALHOU");
        $finish;
    end

    // Limite de seguranca para nao travar se o irq nunca vier
    initial begin
        #(CLK_PERIOD * 5_000_000);
        $display("TESTE FALHOU: tempo esgotado");
        $finish;
    end
endmodule
