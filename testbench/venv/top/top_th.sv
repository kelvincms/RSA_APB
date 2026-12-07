`timescale 1ns/1ns

module top_th;

  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import top_pkg::*;

  // Clock
  logic pclk = 1'b0;
  always #(CLOCK_PERIOD_NS / 2) pclk = ~pclk;

  // Interfaces
  apb_if #(
    .DATA_WIDTH(DATA_WIDTH),
    .ADDR_WIDTH(ADDR_WIDTH)
  ) apb_if_h (.pclk(pclk));

  rsa_if rsa_if_h (.pclk(pclk));

`ifdef GATE_SIM
  // Portas de scan criadas pelo DFT do Genus (só existem na netlist).
  // Em modo funcional ficam em 0; soltas, o mux de scan dos flops propaga X.
  logic scan_en = 1'b0, scanin = 1'b0;
`endif

  // DUV
  top_apb_rsa duv (
    .pclk    (pclk),
    .presetn (apb_if_h.presetn),
    .psel    (apb_if_h.psel),
    .penable (apb_if_h.penable),
    .pwrite  (apb_if_h.pwrite),
    .paddr   (apb_if_h.paddr),
    .pwdata  (apb_if_h.pwdata),
    .prdata  (apb_if_h.prdata),
    .pready  (apb_if_h.pready),
    .pslverr (apb_if_h.pslverr),
    .irq     (rsa_if_h.irq)
`ifdef GATE_SIM
    , .scan_en (scan_en)
    , .scanin  (scanin)
    , .scanout ()
`endif
  );

  // Reset
  initial begin
    apb_if_h.presetn = 1'b0;
    #CLOCK_PERIOD_NS apb_if_h.presetn = 1'b1;
  end

  // ==================================================================
  // Assertions: o que nao passa pelo barramento
  // ==================================================================

  // Transferencias APB concluidas
  wire apb_done = apb_if_h.psel && apb_if_h.penable && apb_if_h.pready;
  wire wr_ok    = apb_done &&  apb_if_h.pwrite && !apb_if_h.pslverr;
  wire rd_done  = apb_done && !apb_if_h.pwrite;

  wire start_ok = wr_ok && apb_if_h.paddr == CTRL_ADDR && apb_if_h.pwdata[0] && !apb_if_h.pwdata[1];
  wire srst_ok  = wr_ok && apb_if_h.paddr == CTRL_ADDR && apb_if_h.pwdata[1];

  // Copia do que foi escrito pelo barramento
  logic [DATA_WIDTH-1:0] m_msg, m_exp, m_mod;
  logic                  ie_done, ie_err;

  always_ff @(posedge pclk or negedge apb_if_h.presetn) begin
    if (!apb_if_h.presetn) begin
      m_msg <= '0;  m_exp <= '0;  m_mod <= '0;
      ie_done <= 1'b0;  ie_err <= 1'b0;
    end
    else if (wr_ok) begin
      case (apb_if_h.paddr)
        MSG_ADDR: m_msg <= apb_if_h.pwdata;
        EXP_ADDR: m_exp <= apb_if_h.pwdata;
        MOD_ADDR: m_mod <= apb_if_h.pwdata;
        IER_ADDR: {ie_err, ie_done} <= apb_if_h.pwdata[1:0];
        default: ;
      endcase
    end
  end

  // ---- Item 19: PREADY sempre em 1 ----
  a_pready: assert property (@(posedge pclk) disable iff (!apb_if_h.presetn)
                             apb_if_h.pready === 1'b1)
    else `uvm_error("TOP_TH", "PREADY baixo: o RSA nao deveria ter wait states")

  // ---- Item 9: IRQ = (DONE && done_ie) || (ERROR && err_ie) ----
  a_irq: assert property (@(posedge pclk) disable iff (!apb_if_h.presetn)
                          (rd_done && apb_if_h.paddr == STATUS_ADDR) |->
                          rsa_if_h.irq == ((apb_if_h.prdata[1] && ie_done) || (apb_if_h.prdata[2] && ie_err)))
    else `uvm_error("TOP_TH", $sformatf("IRQ=%0b incoerente com STATUS=0x%0h e IER={err=%0b,done=%0b}",
                    rsa_if_h.irq, apb_if_h.prdata, ie_err, ie_done))

  c_irq: cover property (@(posedge pclk) disable iff (!apb_if_h.presetn) $rose(rsa_if_h.irq));

  // ---- Item 16: tres loads (MSG, EXP, MOD) depois de cada START ----
  // Usa sinais internos do DUV: so existe na RTL (a netlist do Genus nao tem esses nomes)
`ifndef GATE_SIM
  logic       load_q, done_q;
  int         load_idx;

  always_ff @(posedge pclk or negedge apb_if_h.presetn) begin
    if (!apb_if_h.presetn) begin
      load_q   <= 1'b0;
      done_q   <= 1'b0;
      load_idx <= 0;
    end
    else begin
      load_q <= duv.core_load;
      done_q <= duv.core_done || duv.core_error;

      if (start_ok || srst_ok)
        load_idx <= 0;
      else if (duv.core_load && !load_q) begin
        case (load_idx)
          0: if (duv.core_din !== m_msg)
               `uvm_error("TOP_TH", $sformatf("Load 1: core_din=0x%0h, esperado MSG=0x%0h", duv.core_din, m_msg))
          1: if (duv.core_din !== m_exp)
               `uvm_error("TOP_TH", $sformatf("Load 2: core_din=0x%0h, esperado EXP=0x%0h", duv.core_din, m_exp))
          2: if (duv.core_din !== m_mod)
               `uvm_error("TOP_TH", $sformatf("Load 3: core_din=0x%0h, esperado MOD=0x%0h", duv.core_din, m_mod))
          default:
               `uvm_error("TOP_TH", "Mais de tres loads na mesma operacao")
        endcase
        load_idx <= load_idx + 1;
      end

      // Fim da operacao: os tres loads ja tem que ter acontecido
      if ((duv.core_done || duv.core_error) && !done_q && load_idx != 3)
        `uvm_error("TOP_TH", $sformatf("Operacao terminou com %0d loads (esperado 3)", load_idx))
    end
  end

  c_load3: cover property (@(posedge pclk) disable iff (!apb_if_h.presetn)
                           $rose(duv.core_done) && load_idx == 3);
`endif

endmodule : top_th