#!/bin/bash
# ------------------------------------------------------------------
# Modelo de configuração das ferramentas de CAD.
#
# Copie para setup_env/setup_tools.sh (não versionado) e ajuste para
# a sua máquina:
#
#   cp setup_env/setup_tools.example.sh setup_env/setup_tools.sh
#
# O fluxos/common.sh carrega o setup_tools.sh automaticamente, uma vez
# por shell. Se o arquivo não existir, as ferramentas precisam já estar
# no PATH.
# ------------------------------------------------------------------

# ---------------------------------------------------------
# Licenças: substitua pelos dados do seu servidor (porta@host)
# ---------------------------------------------------------
export CDS_LIC_FILE="<porta>@<servidor_de_licencas>"
export LM_LICENSE_FILE="$CDS_LIC_FILE"

# ---------------------------------------------------------
# Instalação das ferramentas
# ---------------------------------------------------------
CADENCE_TOOLS_DIR="/opt/cadence"   # raiz das instalações

# add_tool <raiz>: põe os binários da ferramenta no PATH
add_tool() {
  export PATH="${PATH}:$1/tools/bin/64bit:$1/tools/bin:$1/bin"
  export LD_LIBRARY_PATH="$1/tools/lib/64bit:$1/tools/lib:${LD_LIBRARY_PATH}"
}

# Ajuste os nomes das pastas para as versões instaladas
add_tool "${CADENCE_TOOLS_DIR}/XCELIUM"     # xrun, xmsdfc       (simulação)
add_tool "${CADENCE_TOOLS_DIR}/VMANAGER"    # imc                (cobertura)
add_tool "${CADENCE_TOOLS_DIR}/CONFRML"     # lec                (lint / equivalência)
add_tool "${CADENCE_TOOLS_DIR}/GENUS"       # genus              (síntese)
add_tool "${CADENCE_TOOLS_DIR}/INNOVUS"     # innovus            (place & route)
add_tool "${CADENCE_TOOLS_DIR}/SSV"         # tempus, voltus     (STA, IR drop)
add_tool "${CADENCE_TOOLS_DIR}/MODUS"       # modus              (ATPG)
add_tool "${CADENCE_TOOLS_DIR}/PEGASUS"     # pegasus            (DRC / LVS)

unset -f add_tool
