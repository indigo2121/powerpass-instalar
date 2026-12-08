#!/usr/bin/env bash
# =============================================================================
#  PowerPASS by PRESIONLAB · instalador para Debian, Ubuntu y Arch Linux
#
#  En una terminal, una sola línea:
#    bash -c "$(curl -fsSL https://raw.githubusercontent.com/indigo2121/powerpass-instalar/main/linux.sh)"
#
#  Copia pública: indigo2121/powerpass-instalar/linux.sh (mantener iguales).
#  Este archivo es público y no contiene nada secreto: pide el código de acceso que PRESIONLAB entrega a cada
#  empresa, lo comprueba y con él baja y abre el instalador de PowerPASS, que sigue guiando paso a paso.
#  Uso solo con autorización de PRESIONLAB. © 2026 PRESIONLAB. Todos los derechos reservados.
# =============================================================================
set -Eeuo pipefail

REPO="${POWERPASS_REPO:-indigo2121/powerpass}"
RUTA="instalador/linux.sh"
FORMATO='^(github_pat_|ghp_)[A-Za-z0-9_]{20,255}$'
ROJO=$'\e[31m'; VERDE=$'\e[32m'; GRIS=$'\e[90m'; NEG=$'\e[1m'; FIN=$'\e[0m'
error() { printf '\n  %s✗ %s%s\n\n' "$ROJO" "$1" "$FIN" >&2; exit 1; }
comprobar() {
  local c; c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 -H "Authorization: Bearer $1" "https://api.github.com/repos/$REPO" || true)
  case "$c" in 200) echo ok ;; 401) echo invalido ;; 403|404) echo sin-acceso ;; *) echo sin-red ;; esac
}

clear 2>/dev/null || true
printf '\n  %sPowerPASS%s%s  %sby PRESIONLAB%s\n  %sControl de gimnasios%s\n\n' "$NEG" "$ROJO" "$FIN" "$GRIS" "$FIN" "$GRIS" "$FIN"
command -v curl >/dev/null || error "Falta curl (Debian/Ubuntu: sudo apt install curl · Arch: sudo pacman -S curl)."
command -v pct >/dev/null && printf '  %s·%s Esto es un nodo Proxmox: lo recomendado es proxmox.sh (crea un contenedor).\n' "$GRIS" "$FIN"
SUDO=""
if [[ $EUID -ne 0 ]]; then
  command -v sudo >/dev/null || error "Ejecútalo como root o instala sudo."
  SUDO=sudo
  printf '  %s·%s Hará falta tu contraseña de administrador (sudo).\n' "$GRIS" "$FIN"
fi

codigo=""
for _ in 1 2 3; do
  read -r -s -p "  Código de acceso (te lo dio PRESIONLAB; no se ve al escribirlo): " c </dev/tty; echo
  c=$(printf '%s' "$c" | tr -d '[:space:]')
  [[ -z "$c" ]] && { echo "  No escribiste ningún código."; continue; }
  [[ "$c" =~ $FORMATO ]] || { echo "  Ese no parece un código de acceso de PowerPASS. Cópialo completo, desde github_pat_ hasta el final."; continue; }
  printf '  %s·%s Comprobando el código…\n' "$GRIS" "$FIN"
  case "$(comprobar "$c")" in
    ok) codigo="$c"; break ;;
    invalido) echo "  Ese código no es válido o ya venció. Revisa que esté completo o pide uno nuevo a PRESIONLAB." ;;
    sin-acceso) echo "  Ese código no tiene acceso a PowerPASS. Pide uno nuevo a PRESIONLAB." ;;
    *) error "No pude hablar con GitHub. Revisa la conexión a internet y vuelve a intentarlo." ;;
  esac
done
[[ -n "$codigo" ]] || error "No se pudo comprobar el código de acceso. Pide ayuda a PRESIONLAB."
printf '  %s✓%s Código de acceso válido\n' "$VERDE" "$FIN"

tmp=$(mktemp); acc=$(mktemp); chmod 600 "$acc"; trap 'rm -f "$tmp" "$acc"' EXIT
printf '%s' "$codigo" >"$acc"
curl -fsSL --max-time 60 -H "Authorization: Bearer $codigo" -H "Accept: application/vnd.github.raw" \
  "https://api.github.com/repos/$REPO/contents/$RUTA?ref=main" -o "$tmp" || error "No pude bajar el instalador. Vuelve a intentarlo en un momento."
head -1 "$tmp" | grep -q '^#!/usr/bin/env bash' || error "El instalador que bajé no es válido. Vuelve a intentarlo en un momento."

# El código viaja en un archivo (no en la línea de comandos, donde se vería en la lista de procesos).
$SUDO env POWERPASS_TOKEN_FILE="$acc" POWERPASS_REPO="$REPO" bash "$tmp"
