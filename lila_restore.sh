#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════════
#  LILA RESTORE — recuperación de Lila en una Mac nueva (un solo comando)
#
#  Uso:
#    curl -fsSL https://raw.githubusercontent.com/SupportMates/lila-restore/main/lila_restore.sh -o lila_restore.sh
#    bash lila_restore.sh
#
#  O bien, si ya tienes el archivo del backup a mano:
#    bash lila_restore.sh /ruta/a/lila_dr_20261206T021226Z.tar.gz.enc
#
#  La passphrase se pide por teclado (está en el Recovery Kit) o se pasa
#  con la variable LILA_DR_PASS.
#
#  Busca el backup en: ruta explícita → iCloud Drive (Lila-Backup) →
#  carpeta actual. Descifra, extrae y restaura todo a ~/.hermes/,
#  ~/.hermes-context/, ~/.openclaw/ y ~/Library/LaunchAgents/.
# ══════════════════════════════════════════════════════════════════════
set -uo pipefail

HERMES_HOME_DIR="${HERMES_HOME:-$HOME/.hermes}"
ICLOUD_DIR="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Lila-Backup"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "════════════════════════════════════════"
echo " LILA RESTORE — SupportMates"
echo "════════════════════════════════════════"

# ── 1. Localizar el backup ──────────────────────────────────────────
ARCH="${1:-}"
if [ -z "$ARCH" ]; then
  if [ -d "$ICLOUD_DIR" ]; then
    ARCH="$(ls -t "$ICLOUD_DIR"/lila_dr_*.tar.gz.enc 2>/dev/null | head -1)"
  fi
fi
if [ -z "$ARCH" ]; then
  ARCH="$(ls -t ./lila_dr_*.tar.gz.enc 2>/dev/null | head -1)"
fi
if [ -z "$ARCH" ] || [ ! -f "$ARCH" ]; then
  echo
  echo "No encontré el archivo del backup."
  echo "Opciones:"
  echo "  1) Inicia sesión en iCloud en esta Mac y espera a que sincronice"
  echo "     la carpeta 'Lila-Backup' (Sistema → Ajustes → Apple ID → iCloud)."
  echo "  2) O descárgalo de Google Drive (cuenta lila@thesupportmates.com,"
  echo "     carpeta 'Lila-DR-Backup') y corre:"
  echo "       bash lila_restore.sh /ruta/al/lila_dr_*.tar.gz.enc"
  exit 1
fi
echo "Backup encontrado: $ARCH"

# ── 2. Passphrase ────────────────────────────────────────────────────
PASS="${LILA_DR_PASS:-}"
if [ -z "$PASS" ]; then
  read -rsp "Passphrase (está en el Recovery Kit): " PASS || true
  echo
fi
[ -n "$PASS" ] || { echo "Passphrase vacía — aborto."; exit 1; }

# ── 3. Descifrar + extraer ───────────────────────────────────────────
echo "Descifrando…"
/usr/bin/openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -salt \
  -in "$ARCH" -out "$TMP/restore.tar.gz" -pass "pass:$PASS" \
  || { echo "ERROR: no se pudo descifrar (passphrase incorrecta o archivo dañado)."; exit 1; }

mkdir -p "$TMP/out"
tar xzf "$TMP/restore.tar.gz" -C "$TMP/out"
SRC="$TMP/out/lila_restore"
[ -d "$SRC" ] || { echo "ERROR: estructura inesperada dentro del backup."; exit 1; }
echo "Backup descifrado y extraído (manifest incluido)."

# ── 4. Restaurar cada pieza ──────────────────────────────────────────
mkdir -p "$HERMES_HOME_DIR"

for item in state.db memory_store.db SOUL.md HEARTBEAT.md config.yaml \
            .env .env.secrets auth.json MANIFEST.json; do
  if [ -e "$SRC/$item" ]; then
    cp -p "$SRC/$item" "$HERMES_HOME_DIR/"
    echo "  ✓ $item"
  fi
done
for d in skills scripts cron data memories references profiles; do
  if [ -d "$SRC/$d" ]; then
    mkdir -p "$HERMES_HOME_DIR/$d"
    cp -Rp "$SRC/$d"/. "$HERMES_HOME_DIR/$d/"
    echo "  ✓ $d/"
  fi
done

if [ -d "$SRC/hermes-context" ]; then
  mkdir -p "$HOME/.hermes-context"
  cp -Rp "$SRC/hermes-context"/. "$HOME/.hermes-context/"
  echo "  ✓ hermes-context/"
fi

mkdir -p "$HOME/.openclaw"
if [ -e "$SRC/openclaw/claude-proxy.py" ]; then
  cp -p "$SRC/openclaw/claude-proxy.py" "$HOME/.openclaw/"
  echo "  ✓ claude-proxy.py"
fi
if [ -d "$SRC/openclaw/workspace-supportmates" ]; then
  mkdir -p "$HOME/.openclaw/workspace/supportmates"
  cp -Rp "$SRC/openclaw/workspace-supportmates"/. "$HOME/.openclaw/workspace/supportmates/"
  echo "  ✓ openclaw workspace/"
fi
if [ -e "$SRC/openclaw/lms.db" ]; then
  cp -p "$SRC/openclaw/lms.db" "$HOME/.openclaw/workspace/"
  echo "  ✓ lms.db"
fi
if [ -d "$SRC/openclaw-backups" ]; then
  mkdir -p "$HOME/openclaw-backups"
  cp -Rp "$SRC/openclaw-backups"/. "$HOME/openclaw-backups/"
  echo "  ✓ openclaw-backups/"
fi

if [ -d "$SRC/LaunchAgents" ]; then
  mkdir -p "$HOME/Library/LaunchAgents"
  cp -p "$SRC/LaunchAgents"/*.plist "$HOME/Library/LaunchAgents/" 2>/dev/null || true
  echo "  ✓ LaunchAgents/"
fi

chmod 600 "$HERMES_HOME_DIR/.env" "$HERMES_HOME_DIR/.env.secrets" 2>/dev/null || true
[ -f "$SRC/vps-home-lila.tar.gz" ] && echo "  ℹ vps-home-lila.tar.gz disponible en el backup (el VPS sigue vivo en GCP)."

# ── 5. Siguientes pasos ──────────────────────────────────────────────
echo
echo "────────────────────────────────────────────"
echo " Datos restaurados. Ahora, en orden:"
echo "────────────────────────────────────────────"
echo " 1) Instala Hermes (si no está):"
echo "      curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash"
echo " 2) Activa los servicios copiados a ~/Library/LaunchAgents"
echo "    (cierra sesión y vuelve a entrar, o cárgalos desde Terminal con launchctl)."
echo " 3) Re-autentica las cuentas:"
echo "      · gog (lila@ y sales@)      · gh auth login (cuenta SupportMates)"
echo "      · Telegram / WhatsApp bot   · Claude CLI (OAuth)"
echo "      · Mercury: la API key vive en el VPS (lila-vps); si el VPS"
echo "        también se perdió, genera una nueva en la UI de Mercury."
echo " 4) Verifica: HEARTBEAT sin rojos + una consulta de Airtable."
echo
echo " Lila está de vuelta. 🎉"
echo "════════════════════════════════════════"
