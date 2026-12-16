#!/bin/bash
set -e
cd "$(dirname "$0")"

# Fluxo completo, uma etapa por Enter. Sem pausas: PAUSA=0 ./run_fluxo.sh
# Operações do teste aleatório (padrão 10): N_OPS=100 ./run_fluxo.sh
etapa() {
  echo
  echo "=================================================="
  echo ">>> $1"
  [ "$PAUSA" = 0 ] || read -rp "    Enter para rodar (Ctrl+C para sair) "
  shift
  "$@"
}

etapa "Conversão V -> SV (LEC eq-4b)"           ./lec/eq-4b.sh
etapa "TB upscale RSA 32b"                      ./xcelium/run_tb_rsa_32b.sh
etapa "Lint APB_RSA_32B"                        ./lec/lint.sh || true
etapa "Regressão UVM (RTL)"                     ./xcelium/regression_uvm.sh
etapa "Cobertura (sem SDF)"                     ./imc/run.sh
etapa "Síntese lógica (Genus)"                  ./genus/run.sh
etapa "LEC RTL x netlist"                       ./lec/svl-netlist.sh
etapa "ATPG stuck-at (Modus)"                   ./modus/run.sh
etapa "Regressão SDF (timing simulation)"       ./xcelium/regression_sdf.sh
etapa "Cobertura (com SDF + sem SDF)"           ./imc/run.sh
etapa "Innovus 01-11 (até a extração)"          ./innovus/run.sh
etapa "Tempus 12 (STA de sign-off)"             ./tempus/run.sh
etapa "LEC RTL x netlist pós-rota"              ./lec/svl-netlist-postroute.sh
etapa "Simulação pós-síntese (VCD) e pós-layout" ./xcelium/run_pos.sh
etapa "Innovus 13-14 (potência e timing)"       ./innovus/run.sh file_innovus_pos.tcl
etapa "Pegasus (DRC e LVS)"                     ./pegasus/run.sh

echo
echo "Fluxo completo."