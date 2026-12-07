# Fluxo de implementação

Do RTL ao GDSII: lint e equivalência, síntese com MMMC e DFT, place & route, extração, STA de sign-off, IR drop e potência. No fim está o que ainda falta (DRC/LVS com Pegasus e sign-off final).

- [Tecnologia](#tecnologia)
- [Ambiente (`common.sh`)](#ambiente-commonsh)
- [Lint e equivalência formal](#lint-e-equivalência-formal)
- [Constraints (SDC)](#constraints-sdc)
- [MMMC](#mmmc)
- [Síntese lógica (Genus)](#síntese-lógica-genus)
- [DFT](#dft)
- [Place & route (Innovus)](#place--route-innovus)
- [Extração de parasitas](#extração-de-parasitas)
- [STA de sign-off (Tempus)](#sta-de-sign-off-tempus)
- [IR drop e potência (Voltus)](#ir-drop-e-potência-voltus)
- [Pendências](#pendências)

---

## Tecnologia

| Item | Valor |
|---|---|
| PDK | GPDK045 (45 nm genérico) |
| Biblioteca de células | `gsclib045` v4.4 |
| Corners de biblioteca | `slow_vdd1v0` e `fast_vdd1v0` |
| Camadas de metal | Metal1 a Metal11 disponíveis. O sinal é roteado até **Metal4** e a alimentação usa Metal5 e Metal6 |
| Tensão | 1,0 V nominal nas bibliotecas. A análise de rail usa VDD de 0,9 V |

O PDK **não** faz parte do repositório. O `common.sh` espera encontrá-lo em `$TECH_DIR/gpdk045_workspace/`.

---

## Ambiente (`common.sh`)

Todo script começa com `source fluxos/common.sh`, que:

- define `PROJ_ROOT`, `DESIGN=apb_rsa` e `TOP_MODULE=top_apb_rsa`;
- lista o RTL em ordem de compilação (`RTL_FILES`, com o package primeiro) e os arquivos UVM (`UVM_FILES`, `UVM_INCDIRS`);
- monta a lista de testes `UVM_TESTS` a partir das pastas de teste;
- carrega `setup_env/setup_tools.sh` (local, não versionado) uma única vez por shell;
- aponta as bibliotecas (`LIB_FILES`, `LIB_V_FILES` e `LEF_FILES`, no corner slow);
- define as saídas em `logs/apb_rsa/<ferramenta>` e `reports/apb_rsa/<ferramenta>` e cria as pastas;
- confere se a lib e todos os arquivos HDL existem antes de chamar qualquer ferramenta.

---

## Lint e equivalência formal

Todas as etapas usam o **Conformal**. Os scripts `.sh` geram o `.do` a cada execução, com os caminhos do ambiente.

| Script | Golden | Revised | Objetivo |
|---|---|---|---|
| `lec/eq-4b.sh` | `designs/v/rsa_4b/rsa_core.v` | `designs/sv/rsa_4b/rsa_core.sv` | Provar que a tradução Verilog → SystemVerilog do core preservou a função |
| `lec/lint.sh` | RTL completo | — | `report rule check -RTL -status FAIL`: regras de RTL violadas |
| `lec/svl-netlist.sh` | RTL completo | netlist do Genus | Provar que a síntese (com DFT e otimizações) não mudou a função |

Detalhes do LEC RTL × netlist:

- `set flatten model -seq_constant`: o Genus remove flops que guardam constantes (o `ID_R`, os bits reservados, `CTRL_R[31:2]`), e o LEC precisa tratá-los como constantes.
- Com DFT, a netlist tem uma cadeia de scan que o RTL não tem. O script detecta `scan_en` na netlist e adiciona `add pin constraints 0 scan_en` e `add ignored outputs scanout` (modo funcional).

---

## Constraints (SDC)

Dois modos de operação, com o mesmo conjunto de restrições e frequências diferentes:

| Parâmetro | `top_apb_rsa_functional.sdc` | `top_apb_rsa_redu_clock.sdc` |
|---|---|---|
| Clock `pclk` | **10 ns (100 MHz)** | **20 ns (50 MHz)** |
| Input delay max / min | 2,0 / 0,5 ns | 2,0 / 0,5 ns |
| Output delay max / min | 2,0 / 0,5 ns | 4,0 / 0,5 ns |
| Uncertainty setup / hold | 0,2 / 0,1 ns | 0,2 / 0,1 ns |
| Input transition | 1,0 ns | 1,0 ns |
| Carga nas saídas | 0,05 pF | 0,05 pF |
| False path | `presetn` (assíncrono) | `presetn` |

O raciocínio: o mestre APB e a interconexão consomem cerca de **20% do período** na entrada e na saída. A incerteza cobre jitter e o skew ainda desconhecido antes do CTS.

Os demais SDCs (`apb_rsa.sdc`, `rsa_core*.sdc`) são de etapas anteriores do projeto (core isolado, primeira versão do top) e não entram no fluxo atual.

---

## MMMC

Arquivo: `fluxos/genus/mmmc.tcl`. Ele é lido pelo Genus, que grava sua própria versão no banco (`genus_db/cmn/top_apb_rsa.mmmc.tcl`), e é essa versão que o Innovus e o Tempus usam.

```text
library sets       Slow1.0 (slow_vdd1v0)        Fast1.0 (fast_vdd1v0)
                         │                             │
timing conditions     T_SLOW                        T_FAST
                         │      RC corner: RC_C        │
delay corners         D_SLOW ──────(gpdk045.tch)─── D_FAST

constraint modes      Functional (10 ns)            Redu_clock (20 ns)

analysis views        AV1 = Functional + D_SLOW     AV3 = Redu_clock + D_SLOW
                      AV2 = Functional + D_FAST     AV4 = Redu_clock + D_FAST

set_analysis_view -setup {AV1 AV2 AV3 AV4} -hold {AV1 AV2 AV3 AV4}
```

| View | Modo | Corner | Pior caso para |
|---|---|---|---|
| **AV1** | Functional (100 MHz) | slow | **setup**: células lentas e período curto |
| **AV2** | Functional (100 MHz) | fast | **hold**: células rápidas |
| **AV3** | Redu_clock (50 MHz) | slow | setup no modo de frequência reduzida |
| **AV4** | Redu_clock (50 MHz) | fast | hold no modo de frequência reduzida (o hold não depende do período) |

Todas as views ficam ativas para setup e hold. É mais conservador e custa pouco num design deste tamanho, e assim qualquer view pode ser a dominante sem precisar mexer na configuração.

O RC corner é único (`RC_C`). Na extração, o arquivo de tecnologia dele é trocado por `typical`, `rcworst` e `rcbest` para avaliar a variação de interconexão (veja [Extração](#extração-de-parasitas)).

---

## Síntese lógica (Genus)

Arquivos: `genus/setup.tcl` → `genus/dft.tcl` → `genus/synthesis.tcl` (pelo `file_genus.tcl`).

| Etapa | Comandos | Saídas |
|---|---|---|
| Setup | `read_mmmc`, `read_physical -lef`, `read_hdl -sv`, `elaborate`, `check_design -all` | relatório de check |
| DFT | `dft.tcl` (abaixo) | regras de DFT, registradores de scan |
| Constraints | `init_design` (SDCs pelo MMMC), `check_timing_intent` | |
| Generic | `syn_generic` (esforço medium) | área e timing genéricos |
| Mapeamento | `syn_map` (esforço high) | datapath, área, potência, portas, timing |
| Scan | `connect_scan_chain` | cadeias |
| Otimização | `syn_opt` (esforço high) | relatórios finais |
| Escrita | `write_hdl`, `write_netlist`, `write_sdc`/`write_sdf` **por view**, `write_scandef`, `write_db -common` | netlist, 4 SDCs, 4 SDFs, scan DEF, banco para o Innovus |

Chaves por variável de ambiente:

| Variável | Padrão | Efeito |
|---|---|---|
| `DFT` | `1` | Insere a cadeia de scan. `DFT=0 ./genus/run.sh` sintetiza sem scan |
| `CLOCK_GATING` | `0` | Com `1`, cada grupo de flops com o mesmo enable ganha uma ICG (`TLATNCA`) no lugar de um mux por flop |

Os SDFs são gerados com `-recrem split -setuphold split -nonegchecks`, compatíveis com a anotação no Xcelium.

---

## DFT

- Estilo **muxed scan**, uma cadeia (`scan_chain_1`).
- O RTL não tem portas de teste. O Genus cria `scan_en` (shift enable, ativo alto), `scanin` e `scanout`. Se um dia o RTL passar a ter essas portas, o script deixa de criá-las sozinho.
- O scan DEF segue para o Innovus (`defIn` no floorplan), e a cadeia é **reordenada** no placement (`scanReorder`), o que encurta o roteamento.
- O floorplan confere se o scan DEF é da mesma síntese que a netlist (pela data de modificação) e para com erro se não for.
- Verificação em modo funcional: LEC com `scan_en = 0`, GLS com as portas de scan presas em 0 e STA com `set_case_analysis 0 scan_en`.

---

## Place & route (Innovus)

Scripts numerados em `fluxos/innovus/`, rodados em sequência numa sessão (`./run.sh` e `source` de cada um). Cada etapa grava DEF e banco (`L0x_*.enc`) em `reports/apb_rsa/innovus/outputs/<etapa>/`.

### 01: Setup
`init_design` com o MMMC, a netlist e o banco do Genus, os LEFs da `gsclib045` e as redes `VDD`/`VSS`.

### 02: Floorplan
- `globalNetConnect` dos pinos de alimentação.
- `floorPlan -su 1.0 0.7 5 5 5 5`: núcleo **quadrado**, **70% de ocupação** e **5 µm** de margem até a borda do die (espaço do anel).
- Importa a cadeia de scan (se houver).
- Pinos: entradas APB e `scanin` à **esquerda** (Metal3), saídas e `scanout` à **direita** (Metal3), `scan_en` no **topo** (Metal4).

### 03: Powerplan
- **Anel** VDD/VSS em volta do núcleo: Metal5 em cima e embaixo, Metal6 nas laterais, cada lado na direção preferencial da sua camada. Largura de 0,3 µm e espaçamento de 0,32 µm.
- **Stripes** verticais em Metal6: 8 pares VDD/VSS, com 0,4 µm de largura e 0,4 µm de espaçamento.
- `sroute -connect corePin`: trilhos em Metal1 ao longo das linhas de células, ligados ao anel e às stripes.

### 04: Placement
Roteamento limitado a **Metal1 até Metal4**, depois `place_design`, `scanReorder` e `assignIoPins`.

### 05: CTS
- **NDR `CTS_2W1S`**: largura dupla de Metal1 a Metal4 nas redes de clock, o que dá menos resistência e mais robustez a eletromigração e crosstalk.
- Route types: `trunk` em Metal3–Metal4 e `top` em Metal4.
- Sequência: `optDesign -preCTS` → `ccopt_design` → `optDesign -postCTS` (setup) → `optDesign -postCTS -hold`, com `timeDesign` de setup e hold entre cada passo.
- Relatórios de skew groups e da árvore de clock.

### 06: Routing
Análise em **OCV**, depois `routeDesign -globalDetail`, `route_opt_design -opt` e `optDesign -postRoute`, com relatório de setup e hold por view (`-expandedViews`).

### 07: Fillers
`refinePlace`, `ecoRoute`, correção de hold pós-rota, inserção de `FILL1` a `FILL64` e `ecoRoute` final.

### 08: Verificação (no Innovus)
`verifyConnectivity` (sinais e VDD/VSS), `verifyGeometry`, `verify_drc` e timing pós-rota. É a verificação **interna** do Innovus, baseada nas regras do LEF. **Não** substitui o DRC/LVS de sign-off (veja [Pendências](#pendências)).

### 09: Saídas
- DEF final.
- Netlist pós-rota e **SDF da AV1**, para a simulação pós-layout (`xrun_rsa_apb.sh innovus`).
- Netlist de **LVS** (`-includePowerGround -excludeLeafCell`): com as ligações de VDD e VSS de cada célula e sem as definições vazias das células.
- **GDSII** com `-merge` do GDS das células da `gsclib045`. O layer map vem do PDK (variável `GDS_MAP_FILE`).

---

## Extração de parasitas

Script: `innovus/11_extraction.tcl` (parte do banco do 09).

| Extração | Motor | Arquivo de tecnologia | Saída |
|---|---|---|---|
| Nativa | Innovus `postRoute`, esforço medium | o do MMMC | `*_nativo.spef` |
| Sign-off | **Quantus** (esforço high) | `qrc/typical` | `*_quantus_typical.spef` |
| Variação | Quantus | `qrc/rcworst` e `qrc/rcbest` | `*_quantus_rcworst.spef` e `*_quantus_rcbest.spef` |

Após cada extração é feito um `timeDesign` de setup e hold por view, para comparar o efeito do extrator e do corner de RC no timing.

---

## STA de sign-off (Tempus)

Script: `tempus/12_sta_tempus.tcl`.

- Entradas: MMMC do Genus, **netlist pós-rota** (09) e **SPEF do Quantus typical** (11).
- Clocks **propagados** (pós-CTS), não mais ideais.
- Modo de análise **OCV com CPPR** (*common path pessimism removal*). Sem o CPPR, o hold fica pessimista na parte comum da árvore de clock.
- Três rodadas, cada uma com setup e hold nas 4 views:
  1. **sem SI**;
  2. **com SI** (crosstalk: delta delay), com relatório de glitch habilitado;
  3. **modo funcional sem scan** (`set_case_analysis 0 scan_en`), sem e com SI. Isso isola os caminhos reais de operação dos caminhos de shift de scan.
- `report_analysis_summary` consolidado para cada rodada.

---

## IR drop e potência (Voltus)

### IR drop estático: `innovus/10_ir_drop.tcl`
- Potência média por instância na view AV1, com atividade de entrada de 0,2 e o período lido do SDC funcional.
- Análise de rail `era_static` da rede **VDD** (0,9 V, limiar de 0,885 V), com o QRC `rcworst`.
- Fontes de tensão no meio de cada lado do anel VDD (arquivo `.pp`, que o script lê da pasta de saída).
- Os resultados são carregados no banco (`read_power_rail_results`) para visualização no Innovus.

### Potência pós-layout: `innovus/13_power.tcl`
- **Sem vetores**: atividade padrão de 0,2 nas entradas, propagada pela lógica.
- **Com vetores**: VCD de uma cifragem completa, gerado pela simulação da netlist (`xcelium/xrun_rsa_apb.sh genus vcd`).
- Potência **por hierarquia**, mostrando quanto consomem o core, o banco de registradores e o sequenciador.

---

## Pendências

| Etapa | Situação |
|---|---|
| **DRC de sign-off (Pegasus)** | Pendente. O `verify_drc` do Innovus (etapa 08) usa só as regras do LEF. O DRC de sign-off precisa rodar o deck de regras completo do PDK sobre o **GDSII** final. |
| **LVS (Pegasus)** | Pendente. A netlist de LVS e o GDSII já são gerados na etapa 09. Falta comparar layout × esquemático (com o CDL das células) e fechar eventuais mismatches. |
| **Sign-off final** | Pendente. Fechar timing, IR drop e DRC/LVS juntos: ECOs a partir dos relatórios do Tempus e do Pegasus, nova extração e STA final em todas as views, e simulação pós-layout com o SDF final. |

Melhorias planejadas (não obrigatórias para o sign-off):

- Gerar os SDFs pós-rota de todas as views (hoje só a AV1) e rodar a regressão UVM completa com eles.
- Automatizar o back-end num único script, como o `run_fluxo.sh` já faz no front-end.
