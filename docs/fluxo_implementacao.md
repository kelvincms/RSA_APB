# Fluxo de implementação

Do RTL ao GDSII: lint e equivalência, síntese com MMMC e DFT, ATPG, place & route, extração, STA de sign-off, IR drop, potência, fechamento de timing, DRC/LVS e LEC pós-rota. Os números da execução com o GPDK045 estão no [README](../README.md#resultados-gpdk045).

- [Tecnologia (`setup_env/tech.sh`)](#tecnologia-setup_envtechsh)
- [Ambiente (`common.sh`)](#ambiente-commonsh)
- [Execução encadeada](#execução-encadeada)
- [Lint e equivalência formal](#lint-e-equivalência-formal)
- [Constraints (SDC)](#constraints-sdc)
- [MMMC](#mmmc)
- [Síntese lógica (Genus)](#síntese-lógica-genus)
- [DFT](#dft)
- [ATPG (Modus)](#atpg-modus)
- [Place & route (Innovus)](#place--route-innovus)
- [Extração de parasitas](#extração-de-parasitas)
- [STA de sign-off (Tempus)](#sta-de-sign-off-tempus)
- [IR drop e potência (Voltus)](#ir-drop-e-potência-voltus)
- [Fechamento de timing](#fechamento-de-timing)
- [DRC e LVS (Pegasus)](#drc-e-lvs-pegasus)
- [Pendências](#pendências)

---

## Tecnologia (`setup_env/tech.sh`)

Os scripts do fluxo **não citam nada do PDK**: bibliotecas, corners, nomes de células, nomes de camadas e decks de verificação vêm de variáveis de ambiente, definidas num **arquivo de tecnologia**.

- `setup_env/tech.sh`: arquivo **local**, não versionado, com a tecnologia de fato usada.
- `setup_env/tech.example.sh`: modelo versionado, preenchido para o **GPDK045** (`gsclib045` v4.4), o PDK genérico da Cadence. O `common.sh` usa esse modelo quando o `tech.sh` não existe.

| Grupo | Variáveis | Quem usa |
|---|---|---|
| Corner de referência | `LIB_FILES`, `LIB_V_FILES`, `LEF_FILES` | LEC, simulação gate-level, Modus, Genus/Innovus (LEF) |
| MMMC | `MMMC_LIB_{WC,WCL,BC,LT}` (uma `.lib` por corner; WCL e LT opcionais) e `MMMC_RC_{WC,WCL,BC,LT}` (opções do `create_rc_corner`) | `genus/mmmc.tcl` |
| SDCs | `SDC_DIR` (opcional: SDCs próprios da tecnologia) | todos |
| Processo e roteamento | `TECH_PROCESS`, `EXTRACT_EFFORT`, `ROUTE_BOTTOM_LAYER` | 01, 04, 06 |
| Camadas | `LAYER_PIN`, `LAYER_RING_H`, `LAYER_RING_V`, `LAYERS_SIGNAL`, `LAYER_CTS_NDR`, `LAYER_CTS_TOP`, `LAYER_CTS_TRUNK_BOTTOM` | 03, 04, 05, `margem_io.tcl` |
| Células | `TAP_CELL`, `TAP_INTERVAL`, `TAP_RULE`, `CTS_BUF_REGEX`, `CTS_INV_REGEX`, `ANTENNA_CELL`, `DECAP_CELLS`, `FILLER_CELLS` | 03, 04, 05, 06, 07, 08 |
| Saídas | `LVS_PHYSICAL_CELLS` (decaps e diodos na netlist de LVS), `GDS_CELL_FILES`, `GDS_MAP_FILE` | 09 |
| IR drop | `IR_EXTRACTION_TECH`, `VDD_NOMINAL`, `VDD_THRESHOLD` | 10 |
| Extração e STA | `QUANTUS_TECH_FILES` (`<nome>=<qrcTechFile>`, opcional), `TEMPUS_SPEF` (SPEF que o Tempus lê) | 11, 12 |
| DRC / LVS | `PVS_DRC_RULES`, `PVS_LVS_RULES`, `PVS_CONTROL_FILE`, `LVS_CDL_FILES` | `pegasus/` |

Uma variável de célula **vazia** desliga a etapa correspondente ou deixa a escolha para a ferramenta: sem `TAP_CELL` não há well taps, sem `DECAP_CELLS` só entram fillers comuns, sem `CTS_*_REGEX` o CCOpt escolhe as células de clock, sem `GDS_CELL_FILES` o GDSII não é gerado, sem `QUANTUS_TECH_FILES` só roda o extrator nativo.

O PDK em si **não** faz parte do repositório.

---

## Ambiente (`common.sh`)

Todo script começa com `source fluxos/common.sh`, que:

- define `PROJ_ROOT`, `DESIGN=apb_rsa` e `TOP_MODULE=top_apb_rsa`;
- lista o RTL em ordem de compilação (`RTL_FILES`, com o package primeiro) e os arquivos UVM (`UVM_FILES`, `UVM_INCDIRS`);
- monta a lista de testes `UVM_TESTS` a partir das pastas de teste;
- carrega `setup_env/setup_tools.sh` (licenças e ferramentas, local) uma única vez por shell;
- carrega o arquivo de tecnologia (`setup_env/tech.sh`, ou o modelo `tech.example.sh`);
- define as saídas em `logs/apb_rsa/<ferramenta>` e `reports/apb_rsa/<ferramenta>` e cria as pastas;
- confere se a lib e todos os arquivos HDL existem antes de chamar qualquer ferramenta.

`fluxos/clean.sh` apaga `logs/` e `reports/` do design e o lixo que as ferramentas deixam nas pastas dos scripts (mostra a lista e pede confirmação; `-y` apaga direto).

---

## Execução encadeada

Cada ferramenta tem um `run.sh` que roda em batch e **sai com código de erro** se um script falhar (os `file_*.tcl` envolvem cada `source` num `catch` e fazem `exit 1`). Assim dá para encadear tudo:

| Script | O que roda |
|---|---|
| `fluxos/run_fluxo.sh` | Fluxo completo, etapa por etapa, com pausa antes de cada uma (`PAUSA=0` roda direto) |
| `fluxos/run.sh` | Genus → LEC → Modus → Xcelium → IMC → back-end |
| `fluxos/run_innovus.sh` | Back-end: Innovus 01–11 → Tempus 12 → LEC pós-rota → simulações pós-síntese/pós-layout → Innovus 13–14 → Pegasus |
| `fluxos/innovus/run.sh` | `file_innovus.tcl` (01 a 11 numa sessão). Com um argumento, roda só aquele script e fica no prompt |
| `fluxos/innovus/run.sh file_innovus_pos.tcl` | 13 e 14 numa sessão nova, a partir do banco do 09 |
| `fluxos/tempus/run.sh` | `file_tempus.tcl` (STA, 12) |

Ordem do `run_fluxo.sh`:

1. LEC Verilog 4b × SV 4b
2. Testbench do core de 32 bits
3. Lint
4. Regressão UVM (RTL)
5. Cobertura (sem SDF)
6. Síntese + DFT
7. LEC RTL × netlist
8. ATPG (Modus)
9. Regressão UVM gate-level com SDF
10. Cobertura (RTL + SDF)
11. Innovus 01–11
12. Tempus (STA)
13. LEC RTL × netlist pós-rota
14. Simulação pós-síntese (VCD) e pós-layout
15. Innovus 13–14 (potência e fechamento de timing)
16. Pegasus (DRC e LVS)

---

## Lint e equivalência formal

Todas as etapas usam o **Conformal**. Os scripts `.sh` geram o `.do` a cada execução, com os caminhos do ambiente.

| Script | Golden | Revised | Objetivo |
|---|---|---|---|
| `lec/eq-4b.sh` | `designs/v/rsa_4b/rsa_core.v` | `designs/sv/rsa_4b/rsa_core.sv` | Provar que a tradução Verilog → SystemVerilog do core preservou a função |
| `lec/lint.sh` | RTL completo | — | `report rule check -RTL -status FAIL`: regras de RTL violadas |
| `lec/svl-netlist.sh` | RTL completo | netlist do Genus | Provar que a síntese (com DFT e otimizações) não mudou a função |
| `lec/svl-netlist-postroute.sh` | RTL completo | netlist pós-rota do Innovus (09) | Provar que CTS, otimizações, correção de hold e ECOs do Innovus não mudaram a função |

Detalhes do LEC RTL × netlist (valem para os dois):

- `set flatten model -seq_constant`: o Genus remove flops que guardam constantes (o `ID_R`, os bits altos de `IER_R` e `STATUS_R`, `CTRL_R[31:2]`), e o LEC precisa tratá-los como constantes. Sem isso, esses flops do RTL ficam sem par, viram valores livres na comparação, e os 32 bits do `PRDATA` aparecem como não equivalentes. Com a opção, todos os pontos comparados ficam equivalentes, e esses flops (mais o `mod_err_ff`, cuja saída não chega a nenhuma porta) aparecem como *unreachable*.
- Com DFT, a netlist tem uma cadeia de scan que o RTL não tem. O script detecta `scan_en` na netlist e adiciona `add pin constraints 0 scan_en` e `add ignored outputs scanout` (modo funcional).

---

## Constraints (SDC)

Três modos de operação, mais um SDC usado só no fechamento de timing:

| Parâmetro | `_functional.sdc` | `_redu_clock.sdc` | `_scan.sdc` | `_functional_apertado.sdc` |
|---|---|---|---|---|
| Clock `pclk` | **4,0 ns** | **3,0 ns** | **6,0 ns** | **2,0 ns** |
| Input delay máx / mín | 0,8 / 0,4 ns | 0,6 / 0,3 ns | 1,2 / 0,6 ns (`scanin`, `scan_en`) | 0,4 / 0,2 ns |
| Output delay máx / mín | 0,8 / 0,4 ns | 0,6 / 0,3 ns | 1,2 / 0,6 ns (`scanout`) | 0,4 / 0,2 ns |
| Uncertainty setup / hold | 0,2 / 0,1 ns | igual | igual | igual |
| Transição nas entradas | 1,0 ns | igual | igual | igual |
| Carga nas saídas | 0,05 pF | igual | igual | igual |
| `scan_en` | `set_case_analysis 0` | `0` | `1` | `0` |
| False paths | `presetn` | `presetn` | `presetn`, entradas e saídas APB | `presetn` |

O raciocínio:

- O mestre APB e a interconexão consomem **20% do período** (máximo) e **10%** (mínimo) na entrada e na saída.
- Nos modos funcionais, `scan_en = 0` tira os caminhos de scan (`scan_en → SE`, `scanin → SI`) da análise. Eles são verificados no modo **Scan**: shift com clock lento, onde o que importa é o **hold** da cadeia (Q de um flop → SI do próximo, quase sem lógica), e o barramento APB fica parado.
- O `10_ir_drop.tcl`, o `13_power.tcl`, o `14_timing_closure.tcl` e o testbench UVM (`CLOCK_PERIOD_NS`, pelo `common.sh`) leem o período direto do SDC, por isso o valor é sempre numérico.

`constraints/top_apb_rsa.pinassign` descreve a função de teste de cada pino para o Modus. Os SDCs em `constraints/Deprecated/` são de etapas anteriores (core isolado, primeira versão do top) e não entram no fluxo.

---

## MMMC

Arquivo: `fluxos/genus/mmmc.tcl`. Ele é lido pelo Genus, que grava sua própria versão no banco (`genus_db/cmn/top_apb_rsa.mmmc.tcl`), e é essa versão que o Innovus e o Tempus usam. Os arquivos de cada corner vêm do arquivo de tecnologia. WC e BC sempre existem; WCL e LT só se `MMMC_LIB_WCL`/`MMMC_LIB_LT` estiverem preenchidos (o GPDK045 só tem slow e fast).

```text
library sets     WORST_CASE      WORST_CASE_LOWTEMP    BEST_CASE       LOW_TEMPERATURE
                      │                 │                  │                 │
timing cond.     T_WORST_CASE    T_WORST_CASE_LOWTEMP  T_BEST_CASE     T_LOW_TEMPERATURE
                      │                 │                  │                 │
delay corners    D_WORST_CASE    D_WORST_CASE_LOWTEMP  D_BEST_CASE     D_LOW_TEMPERATURE
  + RC corner        RC_WC             RC_WCL              RC_BC            RC_LT
                 (RC pior)         (RC pior)           (RC melhor)      (RC melhor)

constraint modes      Functional          Redu_clock          Scan
```

| Corner | Processo | Tensão | Temperatura | Para quê |
|---|---|---|---|---|
| **WC** (worst case) | lento | mínima | máxima | setup |
| **WCL** (worst case, low temp.) | lento | mínima | mínima | setup, cobrindo a **inversão de temperatura** (em nós pequenos, a célula pode ficar mais lenta no frio) |
| **BC** (best case) | rápido | máxima | baixa | hold |
| **LT** (low temperature) | rápido | máxima | mínima | hold |

Cada delay corner junta a biblioteca com o RC corner "do mesmo lado": células lentas com o RC pior (mais atraso de fio), células rápidas com o RC melhor (menos atraso de fio, pior caso para hold).

As views seguem o padrão `<modo>_<corner>` (`FUNC`, `REDU`, `SCAN`). As listas ficam no `common.sh` (`MMMC_SETUP_VIEWS`, `MMMC_HOLD_VIEWS`), e o `mmmc.tcl`, a síntese e o Tempus leem de lá:

| Corners | Setup | Hold |
|---|---|---|
| WC, BC (GPDK045) | `FUNC_WC REDU_WC SCAN_WC` | `FUNC_BC REDU_BC SCAN_BC` |
| WC, WCL, BC, LT | `FUNC_WC FUNC_WCL REDU_WC SCAN_WC` | `FUNC_BC FUNC_LT REDU_BC SCAN_LT` |

Separar as views de setup (corners lentos) das de hold (corners rápidos) é o arranjo padrão: cada verificação roda só onde ela é crítica, e a otimização não gasta esforço corrigindo hold num corner lento onde ele nunca é o pior caso.

---

## Síntese lógica (Genus)

Arquivos: `genus/setup.tcl` → `genus/dft.tcl` → `genus/synthesis.tcl`, pelo `file_genus.tcl` (que para com erro no primeiro script que falhar).

| Etapa | Comandos | Saídas |
|---|---|---|
| Setup | `read_mmmc`, `read_physical -lef`, `read_hdl -sv`, `elaborate`, `check_design -all`. Constantes por **tie cells** (`use_tiehilo_for_const unique`) e sem `assign` na netlist (`remove_assigns`): sem isso o `PREADY` (constante 1) sai como `assign`, sem célula por trás, e o LVS acusa o pino aberto | relatório de check |
| DFT | `dft.tcl` (abaixo) | regras de DFT, registradores de scan |
| Constraints | `init_design` (SDCs pelo MMMC), `check_timing_intent` | |
| Generic | `syn_generic` (esforço medium) | área e timing genéricos |
| Mapeamento | `syn_map` (esforço high) | datapath, área, potência, portas, timing |
| Scan | `connect_scan_chain` | cadeias |
| Otimização | `syn_opt` (esforço high) | relatórios finais |
| Escrita | `write_hdl`, `write_netlist`, `write_sdc` de todas as views, `write_sdf` das views funcionais de setup, `write_scandef`, `write_db -common` | netlist, SDCs, SDFs, scan DEF, banco para o Innovus |

O SDF sai só das views de setup porque o Genus só calcula timing nelas: um `write_sdf` numa view só de hold falha (TUI-614).

Chaves por variável de ambiente:

| Variável | Padrão | Efeito |
|---|---|---|
| `DFT` | `1` | Insere a cadeia de scan. `DFT=0 ./genus/run.sh` sintetiza sem scan |
| `CLOCK_GATING` | `0` | Com `1`, cada grupo de flops com o mesmo enable ganha uma ICG no lugar de um mux por flop |

Os SDFs são gerados com `-recrem split -setuphold split -nonegchecks`, compatíveis com a anotação no Xcelium.

---

## DFT

- Estilo **muxed scan**, uma cadeia (`scan_chain_1`).
- O RTL não tem portas de teste. O Genus cria `scan_en` (shift enable, ativo alto), `scanin` e `scanout`. Se um dia o RTL passar a ter essas portas, o script deixa de criá-las sozinho.
- O scan DEF segue para o Innovus (`defIn` no floorplan), e a cadeia é **reordenada** no placement (`scanReorder`), o que encurta o roteamento.
- O floorplan confere se o scan DEF é da mesma síntese que a netlist (pela data de modificação) e para com erro se não for.
- Modo funcional: LEC com `scan_en = 0`, GLS com as portas de scan presas em 0 e STA com `set_case_analysis 0 scan_en` nos SDCs funcionais. O modo de teste tem SDC e views próprios (`SCAN_*`).

---

## ATPG (Modus)

Script: `fluxos/modus/atpg.tcl`, rodado em batch por `modus/run.sh` (ou passo a passo na GUI com `modus/gui.sh --limpo`). Parte da netlist com scan do Genus e para com erro se ela não tiver a cadeia.

1. `build_model`: netlist + modelos Verilog das células.
2. `build_testmode FULLSCAN` com o `top_apb_rsa.pinassign`: `pclk` como clock de sistema e de shift (`-ES`), `presetn` como reset ativo em 0 (`+SC`), `scan_en` (`+SE`), `scanin` (`SI`) e `scanout` (`SO`).
3. `report_test_structures` e `verify_test_structures`: regras de teste e a cadeia (esperado: 1 cadeia, com os mesmos flops do scan DEF).
4. `build_faultmodel`: falhas **stuck-at** (sem falhas dinâmicas).
5. Testes em dois experimentos, cada um commitado: primeiro a própria cadeia (`create_scanchain_tests`), depois a lógica (`create_logic_tests`, esforço high). A cobertura final soma os dois.
6. Relatórios: estatística de falhas e listas de falhas **redundantes** e **não testadas**, por pino de célula.
7. Vetores em **Verilog** (para simular no Xcelium) e em **STIL**.

---

## Place & route (Innovus)

Scripts numerados em `fluxos/innovus/`, rodados em sequência numa sessão pelo `file_innovus.tcl`. Cada etapa grava DEF e banco (`L0x_*.enc`) em `reports/apb_rsa/innovus/outputs/<etapa>/`.

### 01: Setup
`init_design` com o MMMC, a netlist e o banco do Genus, os LEFs e as redes `VDD`/`VSS`. `setDesignMode -process` com o nó da tecnologia.

### 02: Floorplan
- `globalNetConnect` dos pinos de alimentação.
- `floorPlan -su 1.0 0.7 5 5 5 5`: núcleo **quadrado**, **70% de ocupação** e **5 µm** de margem até a borda do die (espaço do anel).
- Importa a cadeia de scan (se houver).

### 03: Powerplan
- **Anel** VDD/VSS em volta do núcleo: camada horizontal em cima e embaixo, vertical nas laterais, cada lado na direção preferencial da sua camada. Largura de 0,3 µm e espaçamento de 0,32 µm.
- **Well taps**, quando a biblioteca pede (`TAP_CELL`, a cada `TAP_INTERVAL` µm).
- **Stripes** verticais na camada vertical do anel: 8 pares VDD/VSS, com 0,4 µm de largura e 0,4 µm de espaçamento.
- `sroute -connect corePin`: trilhos ao longo das linhas de células, ligados ao anel e às stripes.

### 04: Placement
- Roteamento de sinal limitado às camadas **2 a 4** (a primeira fica para os trilhos e o interior das células).
- **Pinos de I/O posicionados pelo placer** (`-place_global_place_io_pins`), dentro de **pin guides** de 1 µm junto à borda: entradas APB, `scanin` e `scan_en` à esquerda; saídas e `scanout` à direita. Assim cada pino fica perto da lógica que ele alimenta.
- `place_design`, `scanReorder`, `assignIoPins`, `checkPinAssignment` e, se houver taps, `verifyWellTap`.
- **Margem de I/O** (`margem_io.tcl`): route blockages nas camadas de sinal entre o núcleo e a borda do die, o espaço que num chip completo seria de I/O. Só fica livre um canal estreito (±1 µm) na frente de cada pino; o anel de alimentação fica de fora (`-exceptpgnet`).

### 05: CTS
- **NDR `CTS_2W1S`**: largura dupla nas camadas de sinal das redes de clock, o que dá menos resistência e mais robustez a eletromigração e crosstalk.
- Route types: `trunk` entre as camadas 3 e 4, `top` na camada 4.
- **Células de clock dedicadas** (buffers e inversores com subida e descida balanceadas: menos skew e menos distorção de duty cycle), escolhidas por regex exata sobre os nomes da biblioteca.
- Sequência: `optDesign -preCTS` → `ccopt_design` → `optDesign -postCTS` (setup) → `optDesign -postCTS -hold`, com `timeDesign` de setup e hold entre cada passo.
- Relatórios de skew groups e da árvore de clock.

### 06: Routing
- Extração pós-rota configurada (`setExtractRCMode -engine postRoute`).
- **Antena**: `-drouteFixAntenna` (o roteador troca de camada para quebrar fios longos) e, se a biblioteca tem a célula, inserção de **diodos de antena**.
- Análise em **OCV**, depois `routeDesign -globalDetail`, `route_opt_design -opt` e `optDesign -postRoute`, com relatório de setup e hold por view (`-expandedViews`).

### 07: Fillers
`refinePlace`, `ecoRoute`, correção de hold pós-rota, depois **decaps** (`DECAP_CELLS`; com o GPDK045, sem o `DECAP2`, que viola espaçamento de implante no DRC) e **fillers** comuns nos espaços que sobraram, e `ecoRoute` final.

### 08: Verificação (no Innovus)
`verifyConnectivity` (sinais e VDD/VSS), `verifyGeometry`, `verify_drc`, `verifyProcessAntenna`, `verifyWellTap` (distância máxima até um tap), `checkPlace` e timing pós-rota. É a verificação **interna** do Innovus, baseada nas regras do LEF. **Não** substitui o DRC/LVS de sign-off.

### 09: Saídas
- DEF final.
- Netlist pós-rota e **SDF da view `FUNC_WC`**, para a simulação pós-layout (`xrun_rsa_apb.sh innovus`).
- Netlist de **LVS** (`-includePowerGround -excludeLeafCell`): com as ligações de VDD e VSS de cada célula e sem as definições vazias das células. As células físicas de `LVS_PHYSICAL_CELLS` (decaps, diodos de antena) entram com `-includePhysicalCell`: elas têm dispositivos no layout.
- **GDSII** com `-merge` do GDS das células. O layer map vem do PDK (`GDS_MAP_FILE`). Sem o GDS das células ou sem o layer map, o script avisa e segue sem GDSII.
- Banco final `L09_write_outputs.enc`, ponto de partida das sessões do 13/14 e do Tempus.

---

## Extração de parasitas

Script: `innovus/11_extraction.tcl`.

1. **Extrator nativo**: um SPEF por RC corner (`<top>_RC_WC.spef`, ...) e `timeDesign` de setup e hold.
2. **Quantus** (opcional, `QUANTUS_TECH_FILES`): para cada arquivo de tecnologia (com o GPDK045: typical, rcworst e rcbest), extração com esforço alto, `<top>_quantus_<nome>.spef` e `timeDesign`.

Comparar os dois mostra quanto o extrator nativo, usado na otimização, erra. Como o Quantus troca o RC dos corners no banco, o 13/14 partem do banco do 09.

---

## STA de sign-off (Tempus)

Script: `tempus/12_sta_tempus.tcl`, rodado por `tempus/run.sh` (que confere se a netlist do 09 e o SPEF do 11 existem).

- Entradas: MMMC do Genus, **netlist pós-rota** (09) e o SPEF de `TEMPUS_SPEF` (ex.: `quantus_typical`) em todos os RC corners; com `TEMPUS_SPEF` vazio, um SPEF nativo por RC corner.
- Clocks **propagados** (pós-CTS), não mais ideais.
- Modo de análise **OCV com CPPR** (*common path pessimism removal*). Sem o CPPR, o hold fica pessimista na parte comum da árvore de clock.
- Setup nas views de `MMMC_SETUP_VIEWS` e hold nas de `MMMC_HOLD_VIEWS`, em duas rodadas:
  1. **sem SI**;
  2. **com SI** (crosstalk: delta delay), com relatório de glitch habilitado.
- `report_analysis_summary` consolidado para cada rodada.
- O modo funcional já vem com `scan_en = 0` do próprio SDC; a cadeia de scan é checada nas views `SCAN_*`.

---

## IR drop e potência (Voltus)

### IR drop estático: `innovus/10_ir_drop.tcl`
- Potência média por instância na view `FUNC_WC`, com atividade de entrada de 0,2 e o período lido do SDC funcional.
- Análise de rail `era_static` da rede **VDD**, com tensão nominal e limiar de queda do arquivo de tecnologia (`VDD_NOMINAL`, `VDD_THRESHOLD`).
- Fontes de tensão no meio de cada lado do anel VDD, lidas do banco e gravadas num `.pp` (em vez de um arquivo escrito à mão).
- Os resultados são carregados no banco (`read_power_rail_results`) para visualização no Innovus.

### Potência pós-layout: `innovus/13_power.tcl`
Roda numa sessão nova (`file_innovus_pos.tcl`), a partir do banco do 09.
- **Sem vetores**: atividade padrão de 0,2 nas entradas, propagada pela lógica.
- **Com vetores**: VCD de uma cifragem completa, gerado pela simulação da netlist (`xcelium/run_pos.sh`, que também roda a simulação pós-layout com o SDF do Innovus).
- Potência **por hierarquia**, mostrando quanto consomem o core, o banco de registradores e o sequenciador.

---

## Fechamento de timing

Script: `innovus/14_timing_closure.tcl`, na mesma sessão do 13.

1. `timeDesign`, `summaryReport` e `reportGateCount` de referência. Os nomes dos relatórios levam os períodos lidos dos SDCs (ex.: `4ns_pre2ns`).
2. Troca o SDC do modo `Functional` (`update_constraint_mode`) pelo `top_apb_rsa_functional_apertado.sdc` (2 ns) e propaga os clocks de novo.
3. `timeDesign` antes da otimização, `optDesign -postRoute -setup -hold` e os mesmos relatórios depois.
4. Timing final de setup e de hold em diretórios separados (o `optDesign` grava os dois resumos no mesmo lugar, e é fácil ler um pelo outro).

---

## DRC e LVS (Pegasus)

Scripts em `fluxos/pegasus/` (`run.sh` roda os dois). Os decks e o CDL vêm do arquivo de tecnologia; os resultados vão para `reports/apb_rsa/pegasus/{drc,lvs}`.

**DRC** (`pegasus_drc.sh`): roda o deck PVL do PDK sobre o **GDSII** do 09. O deck traz `CELLNAME` no lugar do nome da célula; o script grava uma cópia com o nome do topo.

**LVS** (`pegasus_lvs.sh`): compara o GDSII com a netlist de LVS do 09.
- Esquemático: o **CDL** das células antes do Verilog, que só as instancia.
- `lvs_power_name VDD` e `lvs_ground_name VSS`.
- `lvs_recognize_gates -all`: reconhece portas lógicas nos dois lados, para que a troca de entradas equivalentes de uma porta não vire divergência.
- Comparação plana (células expandidas nos dois lados) e resumo do `.lvsrpt.cls` no fim.

O deck usado deixa a checagem de **densidade de metal** desligada. Ela exige que cada camada cubra entre um mínimo e um máximo da área de cada janela, por causa do CMP. Num bloco pequeno sem *dummy fill* várias camadas ficam quase vazias e violariam o mínimo.

Os dois scripts criam um `HOSTALIASES` local que aponta o nome da máquina para `localhost`. Numa rede onde o DNS resolve o nome da máquina para outro IP, o Pegasus não consegue falar com os próprios subprocessos ("failed to start utility process").

---

## Pendências

O fluxo rodou de ponta a ponta com o GPDK045, com os valores do PDK escritos direto nos scripts. Ficam:

| Item | Situação |
|---|---|
| **Versão parametrizada** | Rodar este repositório inteiro com o `tech.example.sh`. A execução original também analisava setup e hold em todas as views; aqui eles ficam separados. |
| **Redu_clock a 3 ns** | Fecha com o extrator nativo (−18 ps), mas não com o Quantus (−0,44 ns). Otimizar com o RC do Quantus ou relaxar o modo. |
| **Max transition** | 47 redes violando no fim do fluxo. |
| **Potência com VCD** | O escopo do VCD não casa com a netlist pós-rota (0% anotado). |
| **Densidade de metal** | Checagem desligada no deck usado. Precisaria de *dummy fill* e da checagem ligada. |
| **SDFs pós-rota** | Hoje só sai o de `FUNC_WC`. Gerar os das outras views de setup e rodar a regressão UVM com eles. |
| **Vetores do Modus** | Simular os vetores de ATPG no Xcelium, com e sem SDF. |
