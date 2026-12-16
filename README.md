# RSA_APB

Periférico de **exponenciação modular RSA de 32 bits** (`C = Mᴱ mod N`) com interface escravo **AMBA APB**, levado do RTL em SystemVerilog até o layout:

- **RTL**: core RSA de 32 bits + banco de registradores mapeado em memória + sequenciador que alimenta o core.
- **Verificação**: ambiente **UVM** com scoreboard (modelo de referência), cobertura funcional, assertions SVA e regressão de 11 testes. A mesma regressão roda em RTL e em **gate-level com SDF**.
- **Implementação**: lint, equivalência formal (LEC), síntese com **DFT** (scan) e **MMMC** (3 modos × 2 a 4 corners), **ATPG**, place & route, extração de parasitas, STA de sign-off com SI, IR drop, potência, fechamento de timing, **DRC/LVS** e LEC pós-rota. Tudo o que depende do PDK fica num arquivo de tecnologia local, fora do repositório.

> Projeto acadêmico. O fluxo rodou **de ponta a ponta com o GPDK045** a 4 ns (250 MHz), até DRC limpo e LVS em MATCH (ver [Resultados](#resultados-gpdk045)). Essa execução usou os valores do PDK escritos direto nos scripts; a versão parametrizada deste repositório faz os mesmos passos, mas ainda não foi rodada inteira.

---

## Sumário

- [Visão geral da arquitetura](#visão-geral-da-arquitetura)
- [Mapa de registradores](#mapa-de-registradores)
- [Protocolo de uso](#protocolo-de-uso)
- [O core RSA](#o-core-rsa)
- [Verificação](#verificação)
- [Fluxo de implementação](#fluxo-de-implementação)
- [Status do fluxo](#status-do-fluxo)
- [Resultados (GPDK045)](#resultados-gpdk045)
- [Estrutura do repositório](#estrutura-do-repositório)
- [Como rodar](#como-rodar)
- [O que não está no repositório](#o-que-não-está-no-repositório)

Documentação detalhada:

- [`docs/verificacao.md`](docs/verificacao.md): ambiente UVM, sequences, testes, cobertura, assertions e simulação gate-level.
- [`docs/fluxo_implementacao.md`](docs/fluxo_implementacao.md): arquivo de tecnologia, lint, LEC, SDCs, MMMC, síntese, DFT, ATPG, place & route, extração, STA, IR drop, potência, fechamento de timing e DRC/LVS.

---

## Visão geral da arquitetura

```mermaid
flowchart LR
    M[Mestre APB] <-- "psel / penable / pwrite<br/>paddr[11:0] / pwdata[31:0]<br/>prdata / pready / pslverr" --> RF

    subgraph top_apb_rsa
        subgraph u_fsm_reg ["fsm_reg (u_fsm_reg)"]
            RF["reg_file<br/>registradores APB,<br/>PSLVERR, IRQ,<br/>sincronizador de reset"]
            SQ["fsm_reg_file<br/>sequenciador<br/>(carga de M, E, N)"]
            RF -- ctrl_pulse --> SQ
            SQ -- current_state --> RF
        end
        subgraph u_core ["rsa_core_32b (u_core)"]
            CT[rsa_core_ctrl]
            MU["rsa_core_mult<br/>(shift-add)"]
            MD["rsa_core_mod<br/>(divisão por restauração)"]
            CT -- start, m, x --> MU
            MU -- "c = m·x" --> MD
            MD -- "x = c mod n" --> CT
        end
        RF -- "core_load / core_din / core_rst" --> CT
        CT -- "core_dout / done / err" --> RF
    end
    RF -- irq --> M
```

| Módulo | Arquivo | Função |
|---|---|---|
| `apb_rsa_pkg` | `designs/sv/apb_rsa_32b/01_apb_rsa_pkg.sv` | Tipos (fases do APB, estados do sequenciador), índices dos registradores e o valor do `ID` |
| `rsa_core_32b` | `02_rsa_core_32b.sv` | Core RSA: controle (`rsa_core_ctrl`), multiplicador (`rsa_core_mult`) e redução modular (`rsa_core_mod`) |
| `reg_file` | `03_reg_file.sv` | Decodificação APB, registradores, regras de `PSLVERR`, W1C do `STATUS`, `IRQ`, multiplexação de `core_din` |
| `fsm_reg_file` | `04_fsm_reg_file.sv` | Sequenciador: ao `START`, entrega M, E e N ao core em pulsos de `core_load` separados por um ciclo |
| `fsm_reg` | `05_fsm_reg.sv` | Agrupa `reg_file` e `fsm_reg_file` |
| `top_apb_rsa` | `06_top_apb_rsa.sv` | Topo: liga o `fsm_reg` ao core e separa `done`/`err` do core em `core_done` e `core_error` |

Características principais:

- **Clock único** (`pclk`): o core roda no clock do barramento.
- **Zero wait states**: `PREADY` fica sempre em 1.
- **Reset assíncrono** `PRESETn` nos registradores APB. O core tem reset síncrono, gerado por um **sincronizador de 2 flops** (contra metaestabilidade na saída do reset) ou pelo `SRST` de software.
- **Interrupção** por nível: `IRQ = (DONE && DONE_IE) || (ERROR && ERR_IE)`.

---

## Mapa de registradores

Endereços válidos de `0x000` a `0x01C`. O registrador é selecionado por `paddr[4:2]`, e `paddr[1:0]` é ignorado (acesso desalinhado cai no registrador alinhado). Com `paddr[11:5] ≠ 0` (faixa reservada), a escrita é recusada com `PSLVERR` e a leitura devolve 0.

| Offset | Nome | Acesso | Campos | Reset |
|---|---|---|---|---|
| `0x000` | `CTRL` | W (lê 0) | `[0] START`, `[1] SRST`. Pulsos: valem por um ciclo e se limpam sozinhos | `0x0` |
| `0x004` | `STATUS` | R / W1C | `[0] BUSY` (RO), `[1] DONE` (W1C), `[2] ERROR` (W1C) | `0x0` |
| `0x008` | `IER` | RW | `[0] DONE_IE`, `[1] ERR_IE` | `0x0` |
| `0x00C` | `MSG` | RW | Mensagem **M** (32 bits) | `0x0` |
| `0x010` | `EXP` | RW | Expoente **E** (32 bits) | `0x0` |
| `0x014` | `MOD` | RW | Módulo **N** (32 bits) | `0x0` |
| `0x018` | `RESULT` | RO | Resultado **C = Mᴱ mod N** | `0x0` |
| `0x01C` | `ID` | RO | Identificação fixa `0x5253_0200` (`"RS"` em ASCII + versão) | `0x5253_0200` |

### Quando o periférico responde com `PSLVERR`

Só em **escritas**:

| Situação | `PSLVERR` |
|---|---|
| Escrita em `RESULT` ou `ID` (somente leitura) | 1 |
| Escrita em `MSG`, `EXP` ou `MOD` com `BUSY = 1` | 1 |
| `START` (sem `SRST`) com `BUSY = 1` | 1 |
| Endereço na faixa reservada (`paddr[11:5] ≠ 0`) | 1 |
| `SRST`, ou `START + SRST` juntos, a qualquer momento | 0 (aceito) |

Uma escrita recusada não altera nenhum registrador.

### Semântica dos comandos

- **`START`** (`CTRL = 0x1`): limpa `DONE` e `ERROR`, acende `BUSY` e dispara o sequenciador.
- **`SRST`** (`CTRL = 0x2`): aborta a operação, reinicia o core e o sequenciador e zera o `STATUS`. Os operandos (`MSG`, `EXP`, `MOD`) e o último `RESULT` são **mantidos**.
- **`START + SRST`** (`CTRL = 0x3`): o `SRST` vence e nenhuma operação começa.
- **Fim normal**: `RESULT` é atualizado, `DONE` acende e `BUSY` apaga.
- **Erro** (`N = 0`): `ERROR` acende, `BUSY` apaga e `RESULT` **mantém o valor anterior**.

---

## Protocolo de uso

```text
1. Escreve MSG, EXP e MOD
2. (opcional) Escreve IER para habilitar a interrupção de DONE e/ou ERROR
3. Escreve CTRL = 0x1 (START)
4. Espera: IRQ, ou polling de STATUS até DONE (bit 1) ou ERROR (bit 2)
5. Lê RESULT
6. Limpa o flag escrevendo 1 nele em STATUS (W1C): 0x2 limpa DONE, 0x4 limpa ERROR
```

Sequenciador interno (`fsm_reg_file`), disparado pelo `START`:

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> LOAD_0: START
    LOAD_0 --> GAP_0: core_load=1, core_din=MSG
    GAP_0 --> LOAD_1
    LOAD_1 --> GAP_1: core_load=1, core_din=EXP
    GAP_1 --> LOAD_2
    LOAD_2 --> WAIT_CORE: core_load=1, core_din=MOD
    WAIT_CORE --> IDLE: core_done ou core_error
    note right of IDLE
        SRST leva qualquer estado para IDLE
    end note
```

Os ciclos `GAP` existem porque o controle do core espera `core_load` descer entre um operando e outro (`LOAD_x → WAIT_x → LOAD_y`).

---

## O core RSA

O `rsa_core_32b` calcula `Mᴱ mod N` por **multiplicações sucessivas**: o expoente é decrementado a cada passo, e cada passo faz uma multiplicação seguida de uma redução modular.

| Bloco | Algoritmo |
|---|---|
| `rsa_core_ctrl` | Recebe M, E e N; trata os casos `E = 0` (resultado 1), `E = 1` (resultado `M mod N`), `E ≥ 2` (começa com `M·M` e decrementa E) e `N = 0` (erro) |
| `rsa_core_mult` | Multiplicador sequencial **shift-add** de 32×32 → 64 bits, um bit do multiplicador por ciclo |
| `rsa_core_mod` | Redução **64 bits mod 32 bits** por divisão com restauração: alinha N e faz *compare / subtract / shift* |

Como o expoente cai de 1 em 1, a **latência cresce linearmente com E**: com N de 32 bits, cada multiplicação modular leva 138 ciclos e uma cifragem leva **`17 + 138·(E − 1)` ciclos**. N menores deixam cada multiplicação um pouco mais lenta (a redução alinha N antes de subtrair). Por isso os testes usam expoentes pequenos, e o caso de decifração com `E = 2753` e `N = 3233` (cerca de 550 mil ciclos) só roda sob demanda (`+LONG` no testbench dirigido).

A alternativa óbvia é a exponenciação binária (*square-and-multiply*), que o scoreboard usa como modelo de referência: o número de multiplicações passa a depender do **número de bits** de E, e não do seu valor. Com `E = 65537` seriam 17 multiplicações em vez de 65 536, cerca de 3 800 vezes menos ciclos e energia.

**Histórico do core.** O core foi recebido em **Verilog com 4 bits** (`designs/v/rsa_4b`). Ele foi traduzido para **SystemVerilog** (`designs/sv/rsa_4b`), a equivalência entre as duas versões foi provada por **LEC**, e depois o core foi parametrizado para **32 bits** (`designs/sv/rsa_core_32b`, a mesma fonte usada em `apb_rsa_32b/02_rsa_core_32b.sv`).

---

## Verificação

Detalhes em [`docs/verificacao.md`](docs/verificacao.md).

```mermaid
flowchart TB
    subgraph test ["uvm_test (test_base + 10 testes)"]
        subgraph env
            VSQ[vsequencer]
            SB["scoreboard<br/>modelo de referência"]
            COV["rsa_coverage<br/>3 covergroups"]
            subgraph agent ["agent APB"]
                SQR[sequencer] --> DRV[driver]
                MON[monitor]
            end
            VSQ -. apb_sqr .-> SQR
            MON -- analysis port --> SB
            MON -- analysis port --> COV
        end
    end
    DRV --> IF[apb_if]
    IF --> MON
    subgraph top_th
        IF --> DUV[top_apb_rsa]
        DUV --> RIF["rsa_if (irq)"]
        SVA["assertions SVA<br/>PREADY, IRQ, ordem dos loads"]
    end
```

- **Agent APB** (driver, monitor e sequencer) parametrizado pela largura de endereço e de dados, com sequences atômicas `write_reg_seq` e `read_reg_seq`.
- **Virtual sequences**: uma `vseq_base` traz as tarefas de alto nível (`write_reg`, `read_reg`, `wait_done`, `write_reg_chk`, `read_reg_chk`, `apply_reset`). Cada teste troca a sequence via **factory override**.
- **Scoreboard**: espelha os operandos escritos com sucesso e, a cada `START` aceito, calcula o resultado esperado com um modelo *square-and-multiply* de 64 bits. A cada leitura de `RESULT` ou `ID`, compara com o valor esperado.
- **Cobertura funcional**: acessos por endereço × direção, rejeições com `PSLVERR`, comandos de `CTRL`, estados lidos no `STATUS`, W1C, `IER`, faixas do expoente, `N = 0`, `M ≥ N` e escritas durante `BUSY`. A **cobertura de código** (bloco, expressão, toggle, FSM) é mesclada no IMC.
- **Assertions** no harness: `PREADY` sempre 1, coerência de `IRQ` com `STATUS`/`IER` e os três loads (MSG, EXP, MOD, nessa ordem) a cada `START`.

| Teste | O que verifica |
|---|---|
| `test_base` | Leitura do `ID` (smoke test) |
| `test_id` | `ID` correto, e escrita no `ID` recusada com `PSLVERR` |
| `test_reset` | Valores de reset de todos os registradores, e `PRESETn` no meio da simulação |
| `test_rsa_op` | Operações dirigidas: `E = 3`, `E = 0` (CASE0), `E = 1` (CASE1) e `E = 300` |
| `test_rsa_op_random` | 10 operações aleatórias por padrão (`N ≠ 0`, `E < 256`, `M < N`); `N_OPS=100 ./run_fluxo.sh` muda a quantidade |
| `test_rsa_m_ge_n` | `M = N` e 20 operações aleatórias com `M ≥ N` |
| `test_busy_reject` | Escritas em `MSG`, `EXP`, `MOD` e um novo `START` recusados durante `BUSY`, com o resultado intacto |
| `test_srst` | `SRST` no meio da operação, `START + SRST`, recuperação após `SRST` e abort com `E = 0xFFFF_FFFF` |
| `test_div_zero` | `N = 0`: `ERROR`, `BUSY` apagado, `RESULT` preservado, W1C e recuperação |
| `test_ro_write` | Escritas em registradores RO e em endereços reservados, leitura reservada, acesso desalinhado e `CTRL = 0` |
| `test_w1c_ier` | As 4 combinações de `IER` e a semântica W1C de `DONE` e `ERROR`, isolada bit a bit |

A regressão completa roda em **RTL** (`regression_uvm.sh`) e em **gate-level com SDF** (`regression_sdf.sh`, netlist do Genus + SDF da view `FUNC_WC`). Há também testbenches dirigidos autoverificáveis (`testbench/apb_rsa`, `testbench/rsa_core*`).

---

## Fluxo de implementação

Detalhes em [`docs/fluxo_implementacao.md`](docs/fluxo_implementacao.md).

```mermaid
flowchart LR
    A[RTL SV] --> L[Lint<br/>Conformal]
    A --> S[UVM RTL<br/>Xcelium + IMC]
    A --> G[Síntese + DFT<br/>Genus · MMMC]
    G --> E[LEC RTL × netlist<br/>Conformal]
    G --> AT[ATPG<br/>Modus]
    G --> GL[GLS + SDF<br/>Xcelium]
    G --> P[Place & Route<br/>Innovus]
    P --> X[Extração<br/>nativa + Quantus]
    X --> T[STA sign-off + SI<br/>Tempus]
    P --> IR[IR drop / potência<br/>Voltus]
    T --> TC[Fechamento de timing<br/>Innovus]
    P --> D[DRC / LVS<br/>Pegasus]
    P --> LP[LEC pós-rota<br/>+ simulação pós-layout]
```

Resumo da implementação:

- **Tecnologia**: configurada em `setup_env/tech.sh` (local). Os scripts só leem variáveis (bibliotecas por corner, células de clock, taps, decaps, fillers, camadas, decks de DRC/LVS). O modelo `setup_env/tech.example.sh` vem preenchido para o GPDK045. Ele também pode apontar SDCs próprios (`SDC_DIR`).
- **Constraints**: modos `Functional` (4 ns), `Redu_clock` (3 ns) e `Scan` (shift a 6 ns, com `scan_en = 1`). Os modos funcionais fixam `scan_en = 0`. O período do testbench UVM é lido do SDC.
- **MMMC**: corners WC e BC, mais WCL e LT se a biblioteca tiver, cada um com seu RC corner. Setup só nas views lentas, hold só nas rápidas: 6 views com o GPDK045, 8 com 4 corners.
- **DFT e ATPG**: scan com mux e uma cadeia (`scan_en`, `scanin`, `scanout`), criada pelo Genus e reordenada no placement. ATPG stuck-at no Modus (testes da cadeia + lógica), com vetores em Verilog e STIL.
- **Physical design**: núcleo quadrado com 70% de ocupação, pinos posicionados pelo placer dentro de pin guides, margem de I/O bloqueada para sinal, anel e stripes de alimentação, well taps, roteamento de sinal até a camada 4, CTS com NDR de largura dupla, correção de antena, decaps e fillers.
- **Sign-off**: extração nativa e no Quantus, STA no Tempus com OCV + CPPR com e sem SI, IR drop estático, potência sem vetores e com o VCD da simulação, fechamento de timing com `optDesign` pós-rota, DRC e LVS no Pegasus, LEC RTL × netlist pós-rota e simulação pós-layout com SDF.

---

## Status do fluxo

Todas as etapas rodaram com o **GPDK045** (execução de 15/12/2026, exceto onde indicado).

| # | Etapa | Ferramenta | Script | Status |
|---|---|---|---|---|
| 1 | Equivalência Verilog 4b × SV 4b | Conformal LEC | `fluxos/lec/eq-4b.sh` | ✅ |
| 2 | Simulação do core 32b | Xcelium | `fluxos/xcelium/run_tb_rsa_32b.sh` | ✅ |
| 3 | Lint do RTL | Conformal | `fluxos/lec/lint.sh` | ✅ |
| 4 | Regressão UVM (RTL) | Xcelium | `fluxos/xcelium/regression_uvm.sh` | ✅ |
| 5 | Cobertura (merge e relatórios) | IMC | `fluxos/imc/run.sh` | ✅ |
| 6 | Síntese lógica + DFT | Genus | `fluxos/genus/run.sh` | ✅ |
| 7 | LEC RTL × netlist | Conformal LEC | `fluxos/lec/svl-netlist.sh` | ✅ |
| 8 | ATPG stuck-at | Modus | `fluxos/modus/atpg.tcl` | ✅ |
| 9 | Regressão gate-level com SDF | Xcelium | `fluxos/xcelium/regression_sdf.sh` | ✅ |
| 10 | Setup, floorplan, powerplan | Innovus | `fluxos/innovus/01..03_*.tcl` | ✅ |
| 11 | Placement, CTS, routing, fillers | Innovus | `fluxos/innovus/04..07_*.tcl` | ✅ |
| 12 | Verificação física do Innovus | Innovus | `fluxos/innovus/08_verification.tcl` | ✅ |
| 13 | Saídas (DEF, netlists, SDF, GDSII) | Innovus | `fluxos/innovus/09_write_outputs.tcl` | ✅ |
| 14 | IR drop estático | Voltus | `fluxos/innovus/10_ir_drop.tcl` | ✅ |
| 15 | Extração de parasitas (nativa e Quantus) | Innovus / Quantus | `fluxos/innovus/11_extraction.tcl` | ✅ |
| 16 | STA de sign-off (sem e com SI) | Tempus | `fluxos/tempus/12_sta_tempus.tcl` | ✅ |
| 17 | Potência pós-layout | Voltus | `fluxos/innovus/13_power.tcl` | ✅ |
| 18 | Fechamento de timing pós-rota | Innovus | `fluxos/innovus/14_timing_closure.tcl` | ✅ |
| 19 | DRC de sign-off | Pegasus | `fluxos/pegasus/pegasus_drc.sh` | ✅ |
| 20 | LVS | Pegasus | `fluxos/pegasus/pegasus_lvs.sh` | ✅ |
| 21 | LEC RTL × netlist pós-rota | Conformal LEC | `fluxos/lec/svl-netlist-postroute.sh` | ✅ (execução anterior, a 10 ns) |
| 22 | Simulação pós-layout com SDF | Xcelium | `fluxos/xcelium/run_pos.sh` | ✅ |

Pendências:

- Rodar a versão parametrizada deste repositório de ponta a ponta. A execução de 15/12 também analisava setup e hold em todas as 6 views; aqui o setup fica nas lentas e o hold nas rápidas.
- **Redu_clock a 3 ns** não fecha com os parasitas do Quantus (−0,44 ns). O Innovus otimiza com o extrator nativo, que é otimista neste caso: falta otimizar com o RC do Quantus ou relaxar o modo.
- 47 redes com violação de *max transition* no fim do fluxo.
- Potência com vetores: o VCD da simulação pós-síntese não casa com os nomes da netlist pós-rota (0% anotado). Falta acertar o escopo.
- **Densidade de metal**: a checagem está desligada no deck de DRC usado (seria preciso *dummy fill*).
- SDFs pós-rota das outras views; simular os vetores do Modus no Xcelium.

---

## Resultados (GPDK045)

Execução de 15/12/2026: `Functional` a 4 ns, `Redu_clock` a 3 ns e `Scan` a 6 ns, corners slow e fast. Os relatórios não fazem parte do repositório.

| Métrica | Valor |
|---|---|
| Síntese | 3 473 instâncias (706 flops), 11 088 µm² de células; WNS de +609 ps em `Functional` e +0,1 ps em `Redu_clock` |
| Pós-rota | die de 137 × 135 µm, densidade de 81%, 4 360 células (12 830 µm²), das quais 721 de correção de hold |
| Árvore de clock | 43 buffers, skew de 31 ps (slow) e 12 ps (fast) |
| Setup no Tempus (Quantus típico, com SI) | `Functional` **+0,455 ns**; `Scan` +3,19 ns; `Redu_clock` −0,444 ns |
| Extrator nativo × Quantus | WNS do pior modo: −0,005 ns (nativo), −0,350 / −0,459 / −0,599 ns (Quantus rcbest / typical / rcworst) |
| Fechamento a 2 ns | Não fecha: WNS de −0,999 ns depois do `optDesign`, e 100 caminhos de hold passam a violar |
| Potência a 250 MHz | 1,01 mW sem vetores (51% nos flops, 13% na árvore de clock) |
| IR drop estático | 0,71 mV (0,08% de VDD), com uma fonte em cada lado do anel |
| DRC (Pegasus) | 562 checagens, **0 violações** |
| LVS (Pegasus) | **MATCH** |
| ATPG (Modus) | **100%** de cobertura stuck-at (27 814 de 27 815 falhas; 1 redundante) |
| Verificação | UVM 11/11 em RTL e em gate-level com SDF; covergroups 100%, código do DUV 99,35%; LEC RTL × netlist PASS (741 pontos); simulação pós-layout com SDF sem erros |

O que a implementação mostrou:

- **O extrator importa.** O design foi otimizado com o extrator nativo do Innovus, que fecha `Redu_clock` quase no zero (−18 ps). Com os parasitas do Quantus o mesmo layout perde 0,35 a 0,6 ns. O caminho crítico é a redução modular do core (`rsa_core_mod`).
- **LVS pegou o que o Innovus não via.** O `PREADY` é constante (`assign pready = 1'b1`), e o Genus o deixava como `assign`: o pino ficava sem célula por trás e o LVS dava MISMATCH. A correção foi na síntese (`use_tiehilo_for_const unique`, `remove_assigns true`), e o `PREADY` passa a sair de uma TIEHI. Decaps e diodos de antena também precisam entrar na netlist de LVS, porque têm dispositivos no layout.
- **DRC por causa de uma célula.** As 44 violações da primeira rodada eram todas do `DECAP2` encostado numa vizinha (espaçamento de implante). Sem ele na lista de decaps, o DRC fica limpo.
- **LEC com flops constantes.** O Genus remove os flops que só guardam constantes (`ID_R`, bits reservados). Sem `set flatten model -seq_constant`, o LEC acusa os 32 bits do `PRDATA`.
- **Hold custa área.** Com o clock propagado nos corners rápidos, o Innovus insere 721 células de atraso.

---

## Estrutura do repositório

```text
.
├── constraints/                 SDCs (Functional, Redu_clock, Scan e o "apertado" do fechamento),
│                                pinassign do Modus e SDCs legados (Deprecated/)
├── designs/
│   ├── sv/apb_rsa_32b/          RTL do periférico (01..06, em ordem de compilação)
│   ├── sv/rsa_core_32b/         core RSA de 32 bits isolado
│   ├── sv/rsa_4b/               core de 4 bits traduzido para SystemVerilog
│   └── v/rsa_4b/                core de 4 bits original, em Verilog (golden do LEC)
├── testbench/
│   ├── venv/                    ambiente UVM
│   │   ├── agent/               apb_if, seq_item, driver, monitor, sequencer, sequences
│   │   ├── env/                 env, env_config, scoreboard, coverage, vsequencer
│   │   ├── tests/               test_base, vseq_base e testes/<teste>/{test,vseq}_*.svh
│   │   ├── top/                 top (run_test), top_th (harness + SVA), pacotes
│   │   └── sim/files.f          filelist para rodar o UVM avulso
│   ├── apb_rsa/                 testbenches dirigidos do periférico (07: T1..T10; 08: RTL/netlist + VCD)
│   ├── rsa_core/                testbench do core de 4 bits (V e SV)
│   └── rsa_core_32b/            testbench do core de 32 bits
├── fluxos/
│   ├── common.sh                ambiente do projeto (caminhos, arquivos, tecnologia, saídas)
│   ├── run_fluxo.sh             fluxo completo, etapa por etapa
│   ├── run.sh, run_innovus.sh   fluxo completo / só o back-end, em batch
│   ├── clean.sh                 apaga logs, reports e o lixo das ferramentas
│   ├── lec/                     lint, LEC 4b, LEC RTL × netlist (Genus e pós-rota)
│   ├── xcelium/                 simulação UVM, regressões RTL e SDF, TBs dirigidos
│   ├── imc/                     merge e relatórios de cobertura
│   ├── genus/                   síntese (setup, MMMC, DFT, synthesis)
│   ├── modus/                   ATPG (batch e GUI)
│   ├── innovus/                 place & route, IR drop, extração, potência, fechamento (01..14)
│   ├── tempus/                  STA de sign-off (12)
│   └── pegasus/                 DRC e LVS
├── setup_env/
│   ├── setup_tools.example.sh   modelo de configuração de licenças e ferramentas
│   └── tech.example.sh          modelo do arquivo de tecnologia (GPDK045)
└── docs/                        documentação detalhada
```

---

## Como rodar

### Pré-requisitos

- Linux com bash e as ferramentas Cadence: **Xcelium** e **IMC** 24.03, **Conformal** 23.2, **Genus** e **Innovus** 22.1, **Tempus** e **Voltus** (SSV) 23.1, **Modus** e **Pegasus**. Outras versões próximas devem funcionar.
- Um PDK com biblioteca de células. O modelo `setup_env/tech.example.sh` espera o **GPDK045** (`gsclib045_all_v4.4`) em `$TECH_DIR/gpdk045_workspace/` (padrão: `TECH_DIR=$HOME/libs`).

### Configuração

```bash
cp setup_env/setup_tools.example.sh setup_env/setup_tools.sh
# edite: servidor de licenças e caminhos das instalações

cp setup_env/tech.example.sh setup_env/tech.sh
# edite: bibliotecas de cada corner, células, camadas e decks do seu PDK
```

Os dois arquivos copiados estão no `.gitignore`.

Todo script carrega o `fluxos/common.sh`, que define os caminhos, a lista de arquivos e as pastas de saída (`logs/` e `reports/`, criadas na raiz do projeto e ignoradas pelo git).

### Fluxo completo

```bash
cd fluxos
./run_fluxo.sh            # do LEC 4b ao Pegasus, com pausa antes de cada etapa
PAUSA=0 ./run_fluxo.sh    # tudo direto
./clean.sh                # apaga logs/ e reports/ para começar do zero
```

Etapas avulsas:

```bash
./xcelium/run_uvm.sh test_rsa_op_random     # um teste UVM em RTL
UVM_VERBOSITY=UVM_HIGH ./xcelium/run_uvm.sh test_srst
./xcelium/regression_uvm.sh                 # todos os testes em RTL
./genus/run.sh                              # síntese (DFT=0 sem scan; CLOCK_GATING=1 com ICG)
./xcelium/run_sdf.sh test_rsa_op            # um teste em gate-level + SDF (SDF_VIEW=FUNC_WC ou REDU_WC)
./modus/run.sh                              # ATPG (./modus/gui.sh para ver na GUI)
./imc/run.sh                                # merge e relatórios de cobertura
```

### Back-end

```bash
cd fluxos
./run_innovus.sh          # Innovus 01-11 -> Tempus -> LEC pós-rota -> simulações -> Innovus 13-14 -> Pegasus

# ou por partes:
./innovus/run.sh                        # 01 a 11 numa sessão (file_innovus.tcl)
./tempus/run.sh                         # STA de sign-off (12)
./lec/svl-netlist-postroute.sh          # LEC RTL x netlist pós-rota
./xcelium/run_pos.sh                    # VCD pós-síntese (para o 13) e simulação pós-layout
./innovus/run.sh file_innovus_pos.tcl   # 13 e 14, a partir do banco do 09
./pegasus/run.sh                        # DRC e LVS (precisa do GDSII do 09)
./innovus/run.sh 05_cts.tcl             # um script só, e fica no prompt do Innovus
```

Cada etapa grava um banco (`L0x_*.enc`) em `reports/apb_rsa/innovus/outputs/<etapa>`. Dá para retomar de qualquer ponto com `restoreDesign`.

---

## O que não está no repositório

Ficaram de fora, de propósito:

- **Relatórios, logs e bancos das ferramentas** (timing, área, potência, cobertura, ATPG, DRC/LVS, `.enc`, `.db`, SPEF, SDF, netlists, vetores e GDSII). Eles são regerados pelos scripts.
- **Arquivos do PDK e da biblioteca de células** (Liberty, LEF, dados de RC, GDS das células, layer map, decks de DRC/LVS) e o **arquivo de tecnologia** local (`setup_env/tech.sh`), com os nomes e caminhos do PDK usado. São distribuídos sob licença e precisam ser obtidos à parte.
- **Configuração de licenças** da máquina onde o projeto foi desenvolvido (veja `setup_env/setup_tools.example.sh`).
- **Arquivo de refinamento de cobertura** (`.vRefine`). As exclusões aplicadas, com justificativa, estão listadas em [`docs/verificacao.md`](docs/verificacao.md#exclusões-de-cobertura).
