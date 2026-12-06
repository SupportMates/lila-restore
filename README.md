# Lila Restore — SupportMates

Recuperación de **Lila** (el agente de operaciones de SupportMates) en una
Mac nueva, con **un solo comando**.

## El comando

```bash
curl -fsSL https://raw.githubusercontent.com/SupportMates/lila-restore/main/lila_restore.sh -o lila_restore.sh && bash lila_restore.sh
```

## Qué necesitas

1. **La passphrase** del Recovery Kit (llega por correo a Siman y vive en
   `~/RECOVERY_KIT_SupportMates.txt` en la Mac original — guarda una copia
   fuera de la Mac: teléfono, papel, gestor de contraseñas).
2. **El backup cifrado**, una de dos:
   - Inicia sesión en **iCloud** en la Mac nueva (el script lo encuentra
     solo en la carpeta `Lila-Backup`), o
   - Descarga `lila_dr_*.tar.gz.enc` desde **Google Drive**
     (cuenta `lila@thesupportmates.com`, carpeta `Lila-DR-Backup`) y corre:
     `bash lila_restore.sh /ruta/al/archivo.tar.gz.enc`

## Qué restaura

- Memoria completa de Lila (state.db + memoria de hechos), SOUL, skills,
  scripts, flota de crons, config y llaves (`.env` / `.env.secrets`),
  registro de contexto (`~/.hermes-context/`), workspace de OpenClaw,
  claude-proxy, base del LMS y LaunchAgents.
- El backup se genera **cada 24 horas** (03:30 GT), cifrado AES-256, en
  Google Drive + iCloud. Un auto-test restaura y verifica la copia cada
  domingo.

## Después de restaurar

1. Instala Hermes: `curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash`
2. Activa los LaunchAgents restaurados.
3. Re-autentica: Gmail (gog), GitHub, Telegram, WhatsApp, Claude CLI y
   Mercury (la API key vive en el VPS `lila-vps`).

**Tiempo total de recuperación: 1–2 horas.** El negocio no se detiene:
Airtable, Mercury, Gmail y el VPS viven en la nube.

---

*Este repo es público a propósito (debe ser accesible desde una Mac nueva
sin credenciales). No contiene secretos: solo el script de restauración.
La copia canónica del script vive también en el repo privado
`SupportMates/hermes-ops` y dentro de cada backup cifrado.*
