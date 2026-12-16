# Verificação

Este documento descreve como o `top_apb_rsa` é verificado: o ambiente UVM (estrutura, sequences, testes, scoreboard, cobertura e assertions), a regressão em RTL e em gate-level com SDF, e os testbenches dirigidos.

- [Plano de verificação](#plano-de-verificação)
- [Arquitetura do ambiente UVM](#arquitetura-do-ambiente-uvm)
- [Agent APB](#agent-apb)
- [Sequences](#sequences)
- [Testes](#testes)
- [Scoreboard](#scoreboard)
- [Cobertura funcional](#cobertura-funcional)
- [Assertions (SVA)](#assertions-sva)
- [Cobertura de código e exclusões](#cobertura-de-código-e-exclusões)
- [Regressão RTL e gate-level](#regressão-rtl-e-gate-level)
- [Testbenches dirigidos](#testbenches-dirigidos)
- [Lacunas conhecidas](#lacunas-conhecidas)

---

## Plano de verificação

| Funcionalidade | Como é verificada |
|---|---|
| Resultado de `Mᴱ mod N` | Scoreboard com modelo de referência, em operações dirigidas e aleatórias (`test_rsa_op`, `test_rsa_op_random`, `test_rsa_m_ge_n`) |
| Caminhos especiais do core (`E = 0`, `E = 1`, `E ≥ 2`, `E > 255`, `M ≥ N`, `M = N`) | `test_rsa_op`, `test_rsa_m_ge_n` e o covergroup `cg_op` |
| Erro com `N = 0` | `test_div_zero`, `test_w1c_ier` e o bin `cp_mod_zero.zero` |
| Valores de reset e `PRESETn` assíncrono | `test_reset` |
| Registradores RO e faixa reservada | `test_ro_write`, `test_id` |
| Regras de `PSLVERR` | `write_reg_chk` em vários testes e os coverpoints `cp_rejected` e `x_ctrl_err` |
| Proteção durante `BUSY` | `test_busy_reject` e o covergroup `cg_busy` |
| `SRST` (abort, prioridade sobre `START`, recuperação) | `test_srst` |
| W1C de `DONE` e `ERROR`, `IER` | `test_w1c_ier`, `cp_status_w1c` e `cp_ier_wr` |
| `IRQ` | Assertion `a_irq`, conferida a cada leitura de `STATUS`, e o cover `c_irq` |
| `PREADY` sem wait states | Assertion `a_pready`, em todo ciclo |
| Sequenciador entrega M, E, N, nessa ordem | Checker do `top_th` (só em RTL) e o cover `c_load3` |
| Acesso desalinhado | `test_ro_write` |
| Timing real da netlist | Toda a regressão UVM em gate-level com SDF |

---

## Arquitetura do ambiente UVM

```text
top                         (module)  config_db: apb_vif, rsa_vif; run_test()
└── top_th                  (module)  clock (`CLOCK_PERIOD_NS`, do SDC funcional), reset, interfaces, DUV, SVA
    ├── apb_if  apb_if_h
    ├── rsa_if  rsa_if_h    (irq)
    └── top_apb_rsa duv

uvm_test_top : test_<nome>  (extends test_base)
└── env_h : env
    ├── vsequencer_h : vsequencer      (handle apb_sqr -> agent.sequencer_h)
    ├── scoreboard_h : scoreboard      (se env_config.has_scoreboard)
    ├── coverage_h   : rsa_coverage    (uvm_subscriber)
    └── agent_h      : agent
        ├── sequencer_h : sequencer
        ├── driver_h    : driver
        └── monitor_h   : monitor  ──ap──> scoreboard, coverage
```

Decisões de projeto:

- **Parametrização por classe de configuração.** Todas as classes recebem `type cfg`, uma classe com `ADDR_WIDTH` e `DATA_WIDTH`. O teste usa `cfg_rsa` (12 bits de endereço, 32 de dados, de `top_pkg`). Assim o agent APB não fica preso ao RSA e pode ser reaproveitado.
- **Um único `test_base`, troca por factory.** Cada teste estende `test_base` e, no `build_phase`, faz
  `vseq_base #(cfg)::type_id::set_type_override(vseq_<teste> #(cfg)::get_type())`.
  O `run_phase` do `test_base` sempre cria uma `vseq_base` e a inicia no `vsequencer`, e o override decide qual sequence roda de fato.
- **`env_config`** liga ou desliga o scoreboard. O `test_srst` desliga, porque uma operação abortada deixa o modelo sem resultado a comparar. Nesse teste as checagens ficam na própria sequence.
- **Pacotes**: `top_pkg` (endereços e parâmetros) → `agent_pkg` → `env_pkg` → `test_pkg`. O filelist completo está em `fluxos/common.sh` (`UVM_FILES`) e em `testbench/venv/sim/files.f`.

---

## Agent APB

| Classe | Papel |
|---|---|
| `apb_if` | Interface com os sinais APB (`presetn`, `psel`, `penable`, `pwrite`, `paddr`, `pwdata`, `prdata`, `pready`, `pslverr`) |
| `seq_item` | `addr_s`, `data_s`, `write_s` (rand) e `slv_error` (resposta) |
| `driver` | Mestre APB: fase de **setup** (`psel=1`, `penable=0`), depois fase de **access** (`penable=1`) até `pready`. Captura `prdata` (leitura) e `pslverr` no próprio item, que volta para a sequence. Os sinais mudam `DRIVE_SKEW` = 0,3 ns **depois** da borda de `pclk`, como faria um mestre real; as saídas do DUV são amostradas na borda, antes do clock-to-Q (essencial na simulação gate-level com SDF) |
| `monitor` | A cada `psel && penable && pready`, cria um item com endereço, direção, dado (`pwdata` ou `prdata`) e `pslverr` e o publica no analysis port |
| `sequencer` | `uvm_sequencer #(seq_item)` |
| `agent` | Ativo: sequencer + driver + monitor. Passivo: só o monitor |

Cada transferência leva cerca de 3 ciclos de `pclk`.

---

## Sequences

### Sequences do agent

| Sequence | Entrada | Saída |
|---|---|---|
| `write_reg_seq` | `addr`, `data` | `slv_error` |
| `read_reg_seq` | `addr` | `data`, `slv_error` |

### `vseq_base`: virtual sequence base

Roda no `vsequencer` e chama as sequences do agent via `p_sequencer.apb_sqr`. Tem três operandos aleatórios, `m`, `e` e `n`, com as constraints:

```systemverilog
constraint c_mod { n != 0; }
constraint c_exp { e < 256; }   // mantém a latência da simulação aceitável
constraint c_msg { m < n; }
```

Tarefas oferecidas às sequences filhas:

| Tarefa | Descrição |
|---|---|
| `write_reg(addr, data)` | Escrita simples |
| `read_reg(addr, data)` | Leitura simples |
| `write_reg_chk(addr, data, exp_err)` | Escrita que exige um valor específico de `PSLVERR` |
| `read_reg_chk(addr, exp_data)` | Leitura que exige um valor específico |
| `wait_done(max_polls)` | Polling do `STATUS` até `DONE` ou `ERROR`, com timeout |
| `apply_reset(cycles)` | Aplica `PRESETn` pela interface no meio da simulação |

O `body()` padrão só lê o `ID` (é o que o `test_base` executa).

### Virtual sequences dos testes

| Sequence | Herda de | Roteiro |
|---|---|---|
| `vseq_id` | `vseq_base` | Lê o `ID`, tenta escrever `0xDEADBEEF` nele (exige `PSLVERR`), lê de novo |
| `vseq_reset` | `vseq_base` | Confere o reset dos 8 registradores, escreve `MSG = 0xFFFFFFFF`, aplica `PRESETn` por 10 ciclos e confere `MSG = 0` |
| `vseq_rsa_op` | `vseq_base` | `5³ mod 33 = 0x1A`; `E = 0` → 1; `E = 1` → `M mod N`; `E = 300` |
| `vseq_rsa_op_random` | `vseq_base` | `n_ops` vezes (10 por padrão, ou o `+N_OPS=<n>` do xrun): `randomize()`, escreve os operandos, `START`, `wait_done` e lê `RESULT` |
| `vseq_rsa_m_ge_n` | `vseq_rsa_op_random` | Sobrescreve `c_msg` para `m >= n`, faz o caso de borda `M = N` (resultado 0) e roda 20 operações aleatórias |
| `vseq_busy_reject` | `vseq_base` | Dispara uma operação longa (`E = 200`), confirma `BUSY`, exige `PSLVERR` em `MSG`, `EXP`, `MOD` e `START`, e espera o resultado dos operandos **originais** |
| `vseq_srst` | `vseq_base` | Operação de referência; operação longa com `SRST` no meio (`STATUS = 0`, `RESULT` e operandos intactos); `START + SRST` (nada começa); recuperação; abort com `E = 0xFFFFFFFF` e operação normal depois |
| `vseq_div_zero` | `vseq_base` | Operação de referência; `N = 0` (o `START` é aceito); `ERROR = 1`, `BUSY = 0`, `RESULT` preservado; limpeza W1C; nova operação com `N` válido |
| `vseq_ro_write` | `vseq_base` | Escrita em `RESULT`, `ID`, `0x020`, `0x100` e `0xFFC` (todas com `PSLVERR`); leitura reservada devolve 0; `CTRL = 0` aceito sem efeito; `EXP = 0xFFFFFFFF`; escrita e leitura desalinhadas (`0x00F`, `0x00E` → `MSG`) |
| `vseq_w1c_ier` | `vseq_base` | `IER` = 0..3 com leitura de volta; `DONE` resiste à escrita de 0 e à limpeza de `ERROR`; limpeza de `DONE`, de ambos e de `ERROR` isolado; desliga o `IER` |

---

## Testes

| Teste | Virtual sequence | Scoreboard |
|---|---|---|
| `test_base` | `vseq_base` | sim |
| `test_id` | `vseq_id` | sim |
| `test_reset` | `vseq_reset` | sim |
| `test_rsa_op` | `vseq_rsa_op` | sim |
| `test_rsa_op_random` | `vseq_rsa_op_random` | sim |
| `test_rsa_m_ge_n` | `vseq_rsa_m_ge_n` | sim |
| `test_busy_reject` | `vseq_busy_reject` | sim |
| `test_srst` | `vseq_srst` | **não** (operação abortada) |
| `test_div_zero` | `vseq_div_zero` | sim |
| `test_ro_write` | `vseq_ro_write` | sim |
| `test_w1c_ier` | `vseq_w1c_ier` | sim |

A lista é montada automaticamente em `fluxos/common.sh` a partir de `tests/test_base.svh` e `tests/testes/*/test_*.svh`. Basta criar a pasta de um teste novo e incluí-lo em `test_pkg.sv` para ele entrar na regressão.

Um teste **passa** quando o log chega ao `UVM Report Summary` sem nenhum `UVM_ERROR` ou `UVM_FATAL`.

---

## Scoreboard

O `scoreboard` recebe todas as transferências do monitor e:

1. **Espelha os operandos.** Atualiza `msg`, `exp` e `mod` em escritas **aceitas** (sem `PSLVERR`). Escritas recusadas durante `BUSY` não contaminam o modelo.
2. **Calcula o esperado a cada `START` aceito** (`CTRL` com bit 0 = 1 e bit 1 = 0), com um *square-and-multiply* de 64 bits:

   ```systemverilog
   result = 1 % n;  base = m % n;
   for (int i = 0; i < 32; i++) begin
     if (e[i]) result = (result * base) % n;
     base = (base * base) % n;
   end
   ```

   É um algoritmo **diferente** do usado no hardware (multiplicações sucessivas), o que dá independência ao modelo. Com `N = 0`, o esperado não muda, e isso verifica que o `RESULT` é preservado no erro.
3. **Compara** a cada leitura de `RESULT` e a cada leitura de `ID` (`0x5253_0200`).
4. **Resume** no `report_phase` o total de acertos e de erros.

---

## Cobertura funcional

A classe `rsa_coverage` (um `uvm_subscriber`) tem três covergroups, todos com `per_instance = 1`:

### `cg_access`: amostrado a cada transferência

| Coverpoint / cross | Bins |
|---|---|
| `cp_addr` | os 8 registradores + `reserved` (`0x020` em diante) |
| `cp_dir` | `read`, `write` |
| `x_addr_dir` | `cp_addr × cp_dir` |
| `cp_err` | `ok`, `err` |
| `cp_rejected` | escritas recusadas, por endereço (`ctrl`, `msg`, `exp`, `mod`, `result`, `id`, `reserved`) |
| `cp_ctrl_cmd` | `none`, `start`, `srst`, `both` |
| `x_ctrl_err` | `cp_ctrl_cmd × cp_err`, com `ignore_bins` para os casos impossíveis (só `start` pode errar) |
| `cp_status_rd` | `STATUS` lido: `idle`, `busy`, `done`, `error` |
| `cp_status_w1c` | escrita no `STATUS`: `none`, `clear_done`, `clear_error`, `clear_both` |
| `cp_ier_wr` | escrita no `IER`: `none`, `done_ie`, `err_ie`, `both_ie` |

### `cg_op`: amostrado a cada `START` aceito, com os operandos espelhados

| Coverpoint | Bins |
|---|---|
| `cp_exp` | `zero`, `one`, `e_small` (2–15), `e_mid` (16–255), `e_large` (≥ 256) |
| `cp_mod_zero` | `nonzero`, `zero` |
| `cp_m_vs_n` | `m_lt_n`, `m_ge_n` (só com `N ≠ 0`) |

### `cg_busy`: amostrado em escritas enquanto o periférico está ocupado

| Coverpoint | Bins |
|---|---|
| `cp_operand_busy` | escrita em `msg`, `exp` ou `mod` durante `BUSY` |
| `cp_cmd_busy` | `start` ou `srst` durante `BUSY` |

O estado `busy` é inferido pelo próprio subscriber: liga num `START` aceito, desliga num `SRST` e é atualizado a cada leitura de `STATUS`.

---

## Assertions (SVA)

As assertions ficam no harness `top_th` e cobrem o que não passa pelo barramento:

| Nome | Tipo | Propriedade |
|---|---|---|
| `a_pready` | assert | `PREADY === 1` em todo ciclo fora de reset |
| `a_irq` | assert | Em toda leitura de `STATUS`: `irq == (STATUS[1] && done_ie) \|\| (STATUS[2] && err_ie)`, com o `IER` espelhado do barramento |
| `c_irq` | cover | `$rose(irq)` |
| checker de loads | procedural | A cada `START`, o core recebe exatamente 3 `core_load`, com `core_din` = `MSG`, `EXP` e `MOD` nessa ordem. Erro se a operação terminar com menos de 3 loads ou houver um quarto |
| `c_load3` | cover | `$rose(core_done)` com os 3 loads feitos |

O checker de loads olha sinais internos do DUV (`duv.core_load`, `duv.core_din`, `duv.core_done`). Por isso fica dentro de `` `ifndef GATE_SIM ``, já que esses nomes não existem na netlist.

---

## Cobertura de código e exclusões

As simulações rodam com `-coverage all` (bloco, expressão, toggle e FSM) e cada teste grava sua base em `cov_work/scope/<teste>`. O `fluxos/imc/run.sh`:

1. mescla as bases RTL em `merged_uvm` (`merge_uvm.sh`);
2. mescla as bases gate-level em `merged_sdf` (`merge_sdf.sh`), se a regressão SDF já rodou;
3. gera os relatórios de resumo, detalhe, covergroups e itens não cobertos (`report.sh`).

### Exclusões de cobertura

Na base RTL é aplicado um arquivo de refinamento (`testbench/venv/coverage/exclusions.vRefine`, gerado no IMC e não versionado) com as exclusões abaixo. Todas têm justificativa:

| Item excluído | Tipo | Justificativa |
|---|---|---|
| `CTRL_R`, `STATUS_R`, `IER_R` | toggle | Bits reservados, constantes pelo design. Os bits funcionais são verificados por `test_srst`, `test_div_zero` e `test_w1c_ier` |
| `ID_R` | toggle | Constante `0x5253_0200`, conferida por `test_id` e `test_reset` |
| `rsa_core_mod`: estado `ERROR`, transições `CHECK→ERROR` e `ERROR→INIT`, `mod_err`/`mod_err_ff` e os blocos correspondentes | FSM / toggle / bloco | **Inalcançável**: `N = 0` é detectado antes pelo `rsa_core_ctrl` (`WAIT_N → ERROR`), que nunca dispara o `rsa_core_mod` nesse caso |
| `pready` (DUV, `fsm_reg`, `reg_file` e `apb_if`) | toggle | Fixo em 1 pela especificação (zero wait states), conferido em todo ciclo pela `a_pready` |
| `reg_file`: `default` do mux de `prdata` | bloco | **Inalcançável**: `paddr[4:2]` tem 3 bits e cobre os 8 registradores |
| `reg_file`: `ID: ID_R <= ID_VALUE` | bloco | **Inalcançável**: escrita no `ID` sempre recusada com `PSLVERR` antes do decodificador |
| `top_th`: ramos de falha das assertions e do checker | bloco | Código de testbench, que só executa se o DUV errar |
| `apb_if` | tipo | Interface do testbench, fora do escopo de cobertura do DUV |

A análise de cobertura também serviu para achar **código morto no RTL**: o caminho de erro do `rsa_core_mod` é redundante com a checagem feita no `rsa_core_ctrl`.

---

## Regressão RTL e gate-level

| Script | O que faz |
|---|---|
| `fluxos/xcelium/run_uvm.sh <teste>` | Um teste em RTL, com ondas (SHM) e cobertura |
| `fluxos/xcelium/regression_uvm.sh` | Todos os testes em RTL, com resumo de passou/falhou |
| `fluxos/xcelium/run_sdf.sh <teste>` | Um teste em **gate-level**: netlist do Genus + modelos Verilog das células (`LIB_V_FILES`) + SDF |
| `fluxos/xcelium/regression_sdf.sh` | Todos os testes em gate-level com SDF |
| `fluxos/xcelium/run.sh [teste]` | As duas regressões em sequência |

Detalhes da simulação gate-level:

- O SDF anotado é o da view **FUNC_WC** (modo `Functional` no corner lento) por padrão. `SDF_VIEW=REDU_WC` (ou `FUNC_WCL`, com 4 corners) escolhe outra view; o Genus só grava SDF das views de setup.
- O clock do testbench segue o SDC funcional: o `common.sh` lê o período do `create_clock` e o `run_uvm.sh`/`run_sdf.sh` passam `+define+PCLK_PERIOD_NS` para o `top_pkg.sv` (`CLOCK_PERIOD_NS`, 4 ns com o GPDK045). Como o período pode ser fracionário, todo o ambiente usa `timescale 1ns/1ps`.
- `MTM_CONTROL = "MAXIMUM"`, `-nontcglitch` e um único `.cmd` de SDF para todos os testes (assim o `xrun` não re-elabora a cada teste).
- `+define+GATE_SIM`: liga no `top_th` as portas de scan criadas pelo DFT (`scan_en = scanin = 0`; soltas, o mux de scan propagaria X) e desliga o checker que lê sinais internos.
- A cobertura gate-level vai para bases `sdf_<teste>` separadas e é mesclada em `merged_sdf`.
- A GLS achou um X que o RTL escondia: o contador `a_cnt` do `rsa_core_mod` não tinha reset, e na netlist o mux que o realimenta nunca saía de X. Ele ganhou um reset síncrono.

---

## Testbenches dirigidos

Anteriores ao UVM, continuam úteis como smoke tests rápidos:

| Testbench | Script | Conteúdo |
|---|---|---|
| `testbench/rsa_core/rsa_core_tb.{v,sv}` | — | Core de 4 bits (Verilog original e versão SV) |
| `testbench/rsa_core_32b/rsa_core_32b_tb.sv` | `fluxos/xcelium/run_tb_rsa_32b.sh` | Core de 32 bits isolado |
| `testbench/apb_rsa/07_tb_top_apb_rsa.sv` | `fluxos/xcelium/run_tb.sh` | Autoverificável, cenários T1 a T10: reset e `ID`, leitura e escrita, operação por polling, operação com `irq` e W1C, erro com `N = 0`, recuperação, `PSLVERR`, `SRST`, decifração longa (`+LONG`), `E = 0` e `E = 1` |
| `testbench/apb_rsa/08_top_apb_rsa_tb.sv` | `fluxos/xcelium/xrun_rsa_apb.sh rtl\|genus\|innovus [vcd]` | Mestre APB simples com modelo de referência. Roda no RTL, na netlist do Genus ou na netlist pós-rota do Innovus (com SDF), e pode gravar o **VCD** de uma cifragem completa para a análise de potência |

---

## Lacunas conhecidas

- Nenhum teste completa uma operação com o bit 31 de `E` em 1: a latência cresce com o valor de `E` (cerca de 2³¹ multiplicações). O `test_srst` escreve `0xFFFF_FFFF` em `EXP`, mas aborta com `SRST`.
- `prdata = 0` fora da fase ACCESS de leitura não tem assertion.
- O espelhamento de `paddr[1:0]` (byte) é exercitado só pelo `test_ro_write`.
