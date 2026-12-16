#!/bin/bash
# Apaga tudo o que os fluxos geram, para começar do zero:
#   - logs/$DESIGN e reports/$DESIGN inteiros ($LOG_DIR e $REPORT_DIR)
#   - o lixo que as ferramentas deixam nas pastas dos scripts (fluxos/<ferramenta>/)
# Scripts, constraints, o layerMap e as preferências de GUI (.cadence, .simvision) ficam.
#   ./clean.sh       -> mostra o que vai apagar e pede confirmação
#   ./clean.sh -y    -> apaga sem perguntar
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/common.sh"
cd "$DIR"

# Trava de segurança: só apaga dentro do projeto
for d in "$LOG_DIR" "$REPORT_DIR"; do
  case "$d" in
    "$PROJ_ROOT"/logs/?*|"$PROJ_ROOT"/reports/?*) ;;
    *) echo "ERRO: caminho inesperado, nada apagado: $d" >&2; exit 1 ;;
  esac
done

shopt -s nullglob dotglob
ALVOS=(
  "$LOG_DIR" "$REPORT_DIR"
  # Genus
  genus/genus.cmd* genus/genus.log*
  # Innovus
  innovus/innovus.cmd* innovus/innovus.log* innovus/innovus_temp_*
  innovus/extLogDir innovus/timingReports innovus/summaryReport innovus/work
  innovus/cellIDMap innovus/.stat innovus/rpt innovus/tmp innovus/teste
  innovus/pm.ob innovus/rc_model.bin innovus/.timing_file_*
  innovus/*.conn.rpt* innovus/*.geom.rpt* innovus/voltus_*.rpt
  # Tempus
  tempus/tempus.cmd* tempus/tempus.log* tempus/*.btarpt
  # Xcelium
  xcelium/*.sdf.X xcelium/waveform.* xcelium/xmsdfc.log xcelium/xrun.key
  xcelium/xrun.history xcelium/xcelium.d xcelium/*.shm
  # IMC
  imc/imc.key imc/imc.log imc/mdv.log
)
shopt -u nullglob dotglob

# Só o que existe
EXISTE=()
for a in "${ALVOS[@]}"; do
  [ -e "$a" ] || [ -L "$a" ] && EXISTE+=("$a")
done

if [ ${#EXISTE[@]} -eq 0 ]; then
  echo "Nada para apagar."
  exit 0
fi

echo "Vai apagar:"
printf '  %s\n' "${EXISTE[@]}"

if [ "$1" != -y ]; then
  read -rp "Confirma? [s/N] " r
  [ "$r" = s ] || [ "$r" = S ] || { echo "Cancelado."; exit 0; }
fi

rm -rf -- "${EXISTE[@]}"
echo "Limpo."
