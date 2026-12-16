####################################################################################################
## ATPG stuck-at (Modus) sobre a netlist com scan da síntese (genus, DFT=1)
## Batch: ./run.sh
## GUI  : ./gui.sh --limpo e, no console do Modus, "source <caminho>/atpg.tcl" (ou um bloco de cada vez)
## As variáveis vêm do common.sh, carregado pelos dois scripts
####################################################################################################

set TOP       $::env(TOP_MODULE)
set NETLIST   $::env(NETLIST)                     ;# netlist final do Genus, já com a cadeia ligada
set STD_VLOG  [join $::env(LIB_V_FILES) ,]        ;# modelos Verilog das células
set ASSIGN    $::env(SDC_DIR)/${TOP}.pinassign    ;# clock, reset e pinos de scan
set _OUTPUTS_PATH $::env(MODUS_OUT_DIR)
set _REPORTS_PATH $::env(MODUS_RPT_DIR)
set TESTMODE  FULLSCAN

# Base do Modus (tbdata/testresults) numa pasta própria dentro das saídas
set_db workdir ${_OUTPUTS_PATH}/workdir

# 1. Modelo: netlist + células
build_model -designsource $NETLIST -techlib $STD_VLOG -designtop $TOP -allowmissingmodules no

# 2. Testmode FULLSCAN com as funções de teste dos pinos
build_testmode -testmode $TESTMODE -assignfile $ASSIGN -modedef FULLSCAN

# 3. Regras de teste e cadeia de scan (esperado: 1 cadeia, mesmos flops do scan_chain.def)
report_test_structures -testmode $TESTMODE -logfile ${_REPORTS_PATH}/test_structures.rpt
verify_test_structures -testmode $TESTMODE -logfile ${_REPORTS_PATH}/verify_test_structures.rpt

# 4. Falhas stuck-at
build_faultmodel -includedynamic no

# 5. Testes: primeiro a própria cadeia (shift), depois a lógica (ATPG combinacional via scan).
#    Cada experimento é commitado, então a cobertura final soma os dois.
create_scanchain_tests -testmode $TESTMODE -experiment scan
commit_tests           -testmode $TESTMODE -inexperiment scan

create_logic_tests -testmode $TESTMODE -experiment logic -effort high
commit_tests       -testmode $TESTMODE -inexperiment logic

# 6. Relatórios (cobertura acumulada no testmode, após os commits)
report_fault_statistics -testmode $TESTMODE -logfile ${_REPORTS_PATH}/fault_statistics.rpt
report_faults -testmode $TESTMODE -faultstatus redundant -faultlocation cellpin \
              -logfile ${_REPORTS_PATH}/faults_redundant.rpt
report_faults -testmode $TESTMODE -faultstatus untested -faultlocation cellpin \
              -logfile ${_REPORTS_PATH}/faults_untested.rpt

# 7. Vetores em Verilog (simulação no Xcelium) e STIL
write_vectors -testmode $TESTMODE -language verilog -scanformat serial -exportdir ${_OUTPUTS_PATH}/vectors
write_vectors -testmode $TESTMODE -language stil    -exportdir ${_OUTPUTS_PATH}/vectors
