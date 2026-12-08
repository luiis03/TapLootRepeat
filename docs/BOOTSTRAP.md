# BOOTSTRAP — configuración automática de una sesión nueva

> **Para Claude, no para el autor.** Ejecútalo tú cuando el hook de inicio diga **"ENTORNO SIN CONFIGURAR"**, o cuando el autor diga "configura el entorno". El autor **no quiere guías**: haz tú todo lo que se pueda hacer desde la terminal y pídele solo lo que exige su mano (iniciar sesión, aceptar permisos), **en una sola lista corta al final**.
> Es idempotente: se puede repetir sin riesgo.

## 1. Avisa y ejecuta el instalador
Di en una línea: "Configuro el entorno del proyecto (Python, gdtoolkit, Godot 4.7.2, GitHub CLI y plugins). Si Windows pide permiso, acéptalo."

**Windows** (la Bash de Claude Code es Git Bash):
```bash
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/setup/setup-windows.ps1
```
Usa un tiempo límite de 10 minutos (Godot pesa unos 80 MB). El script:
- busca o instala **Python 3.12** (usuario, sin administrador);
- instala **gdtoolkit 4.x**;
- descarga **Godot 4.7.2**, verifica su **SHA512** y lo deja en `%LOCALAPPDATA%\Skord\Godot\4.7.2\`, con la variable `GODOT`;
- instala **GitHub CLI**;
- intenta instalar los plugins `godot-prompter` y `code-review`;
- escribe `.claude/skord.local.json` (estado) y `.claude/skord.python` (el Python de los hooks).

Cada línea de salida es `OK`, `FALTA` o `ERROR` seguida del componente.

**macOS o Linux** (por si acaso): instala gdtoolkit con `python3 -m pip install --user "gdtoolkit==4.*"`, descarga Godot 4.7.2 de `github.com/godotengine/godot-builds/releases` (verificando `SHA512-SUMS.txt`) y escribe tú `.claude/skord.local.json` con el mismo formato.

## 2. Arregla lo que haya fallado
- **`winget` no existe:** es la app "Instalador de aplicaciones" de la Microsoft Store. Pídeselo al autor en la lista final y vuelve a ejecutar el script después.
- **ERROR en godot:** reintenta una vez. Si el checksum falla, **no** uses el archivo y avisa.
- **ERROR en python o gdtoolkit:** revisa la salida, corrige y vuelve a ejecutar el script.
- **El PATH** de esta sesión no se refresca. Para comprobar las herramientas, usa las rutas de `.claude/skord.local.json`, no los nombres sueltos.

Comprueba el resultado:
```bash
bash .claude/hooks/run.sh session-start </dev/null
```
Ya no debe decir "ENTORNO SIN CONFIGURAR".

## 3. Lo que todavía puedes hacer tú
1. **Identidad de git:** si `git config user.email` está vacío, pregunta al autor qué nombre y correo usar. Sugiere el correo *noreply* de GitHub por privacidad. Después aplica `git config user.name` y `git config user.email`.
2. **GitHub CLI:** si `gh_auth` es `false`, ejecuta `gh auth login --hostname github.com --git-protocol https --web`, pasa al autor el **código de un solo uso** que aparece y espera a que lo confirme en el navegador.
3. **Plugins:** si `plugins` no es `instalados`, el autor los activa al aceptar el aviso de plugins del proyecto. Si no aparece, va a la lista final: "escribe `/plugin install godot-prompter@skillsmith` y `/plugin install code-review@claude-plugins-official`".
4. **Claude in Chrome:** comprueba si tienes las herramientas `mcp__claude-in-chrome__*` (o `enable__mcp__claude-in-chrome`).
   - Si las tienes, lee la skill `chrome-browser`.
   - Abre **higgsfield.ai** y **midjourney.com** en pestañas nuevas y comprueba **solo** si hay sesión iniciada. **No generes nada.**
   - En Higgsfield, anota qué modelos aparecen como ilimitados.
5. **Google Sheets:** comprueba si hay herramientas de un conector de Google Sheets.

## 4. Registra el estado y pide lo que falte (una sola vez)
Guarda los pasos del autor en `user_steps` dentro de `.claude/skord.local.json` (`true` = hecho):
```bash
"$(cat .claude/skord.python)" - <<'PY'
import json, pathlib
p = pathlib.Path(".claude/skord.local.json")
s = json.loads(p.read_text(encoding="utf-8-sig"))
s["user_steps"] = {  # ajusta cada valor según lo comprobado
    "git_identity": True, "gh_auth": True, "plugins": True,
    "claude_in_chrome": True, "higgsfield_sesion": True,
    "midjourney_sesion": True, "google_sheets": True,
}
p.write_text(json.dumps(s, indent=2, ensure_ascii=False), encoding="utf-8")
PY
```

Después, **un único mensaje** al autor:
- Tabla corta con lo configurado: ✅ / ❌ por componente, con su versión.
- **Solo** lo pendiente que exige su mano, cada cosa en una línea. Por ejemplo:
  - Instalar la extensión **Claude in Chrome** (Chrome Web Store) y activarla en la app de Claude.
  - Iniciar sesión en higgsfield.ai y midjourney.com en ese Chrome.
  - Conectar **Google Sheets** en claude.ai → Ajustes → Conectores.
  - Aceptar el aviso de plugins del proyecto.
- Cierre: "Cuando lo tengas, dime **listo** y lo compruebo." Al recibirlo, repite los pasos 3 y 4.

## 5. Terminado
Cuando todo esté en ✅, dilo en una línea y propone continuar con el estado actual de `CLAUDE.md` (hoy: **hito 0**). No hagas commit de `.claude/skord.local.json` ni de `.claude/skord.python`: son de este equipo y están en `.gitignore`.
