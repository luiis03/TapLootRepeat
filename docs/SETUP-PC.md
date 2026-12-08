# Instalación en el PC (Windows 10/11)

Guía para dejar el PC listo y continuar el proyecto con Claude Code, Claude in Chrome, Higgsfield y Midjourney. Sigue los pasos en orden; cada uno dice cómo comprobar que ha ido bien.

> Abre **PowerShell** para los comandos (botón derecho en Inicio → "Terminal" o "Windows PowerShell").
> `winget` viene con Windows 11 y con las versiones actuales de Windows 10.

## 1. Programas base

| Programa | Para qué | Instalación | Comprobación |
|---|---|---|---|
| **Git for Windows** | Repo y **Git Bash** (Claude Code y los hooks lo necesitan) | `winget install --id Git.Git -e` | `git --version` |
| **Python 3.12** | Hooks, gdtoolkit, scripts de datos y simulador | `winget install --id Python.Python.3.12 -e`. En el instalador, marca **"Add python.exe to PATH"** | `python --version` |
| **GitHub CLI** | PR, issues y milestones | `winget install --id GitHub.cli -e` y después `gh auth login` | `gh auth status` |
| **Google Chrome** | Claude in Chrome (Higgsfield, Midjourney) | `winget install --id Google.Chrome -e` (si no lo tienes) | — |

Cierra y vuelve a abrir PowerShell después de instalar, para que se actualice el PATH.

> Si `python --version` abre la Microsoft Store: ve a Configuración → Aplicaciones → Configuración avanzada de aplicaciones → **Alias de ejecución de aplicaciones** y desactiva `python.exe` y `python3.exe`.

## 2. Godot 4.7.2 (versión fijada del proyecto)
1. Descarga **Godot 4.7.2 stable — Standard (no .NET), Windows 64-bit** desde la web oficial: godotengine.org → Download → Windows (o "Previous versions" si ya hay otra más nueva).
2. Descomprime en `C:\Tools\Godot\`. Dentro habrá dos ejecutables: `Godot_v4.7.2-stable_win64.exe` (editor) y `Godot_v4.7.2-stable_win64_console.exe` (consola).
3. Crea la variable de entorno **`GODOT`** apuntando al de **consola**, que es el que usan los tests y los hooks:
   ```powershell
   [Environment]::SetEnvironmentVariable("GODOT", "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe", "User")
   ```
4. Cierra y abre PowerShell. Comprueba: `& $env:GODOT --version` → debe empezar por `4.7.2.stable`.

## 3. gdtoolkit (formato y lint de GDScript)
```powershell
python -m pip install --user "gdtoolkit==4.*"
```
Comprobación: `gdformat --version`. Si no se encuentra, añade al PATH la carpeta de scripts que indique pip (normalmente `%APPDATA%\Python\Python312\Scripts`).

## 4. Claude Code
- **App de escritorio de Claude** (recomendada, porque integra Claude in Chrome): descárgala de claude.ai/download, inicia sesión y abre la sección **Code**.
- O bien el **CLI**: en PowerShell, `irm https://claude.ai/install.ps1 | iex`, y después `claude` dentro de la carpeta del repo.

## 5. Clonar el repo
```powershell
mkdir C:\Proyectos; cd C:\Proyectos
git clone https://github.com/luiis03/TapLootRepeat.git
cd TapLootRepeat
git checkout claude/tap-reach-diablo-game-plan-t7uyw5   # hasta que se fusione a main
```
> El repo fuerza finales de línea **LF** (`.gitattributes`), así que los scripts de los hooks funcionan bien en Windows.

## 6. Primera sesión de Claude Code en el repo
1. Abre Claude Code en `C:\Proyectos\TapLootRepeat`.
2. Al abrirlo, Claude Code pregunta si **confías en la carpeta** y si instala los **plugins del proyecto** (`godot-prompter` y `code-review`, declarados en `.claude/settings.json`). Acepta.
   - Si no lo pregunta, instálalos a mano:
     ```
     /plugin marketplace add jame581/skillsmith
     /plugin install godot-prompter@skillsmith
     /plugin marketplace add anthropics/claude-plugins-official
     /plugin install code-review@claude-plugins-official
     ```
3. Comprueba que los hooks funcionan. Al empezar la sesión, Claude debe recibir un "Skörd — estado del entorno" con la versión de Godot. Si dice que falta Godot o gdtoolkit, revisa los pasos 2 y 3.
4. Comprueba que ve los agentes y las skills: escribe `/` y busca `balance-check`, `art-bible` y `higgsfield-chrome`.

## 7. Claude in Chrome (para Higgsfield y Midjourney ilimitados)
1. Instala la extensión **Claude in Chrome** desde la Chrome Web Store e inicia sesión con tu cuenta de Claude.
2. En la app de escritorio de Claude, activa el uso de Chrome desde Code (Claude te pedirá permiso la primera vez).
3. En Chrome, **inicia sesión** en higgsfield.ai (plan ilimitado) y en midjourney.com.
4. Da permiso a Claude para esos dos sitios cuando lo pida.
5. Prueba: pide a Claude "abre higgsfield.ai en una pestaña nueva y dime qué modelos aparecen como ilimitados", **sin generar nada**.

## 8. Conectores (en claude.ai → Ajustes → Conectores)
- **Google Sheets:** conéctalo. Crearemos una hoja "Skörd — Balance" que se exporta a `balance/*.csv`.
- **Higgsfield:** puedes dejarlo conectado, pero **gasta créditos**. El trabajo diario de arte va por Claude in Chrome (ilimitado).
- **GitHub:** ya funciona con `gh` (paso 1).

## 9. Lista final de comprobación
- [ ] `git --version`, `python --version`, `gh auth status`
- [ ] `& $env:GODOT --version` → 4.7.2
- [ ] `gdformat --version`
- [ ] Claude Code abre el repo, muestra el estado del entorno y tiene `godot-prompter` y `code-review`
- [ ] Claude in Chrome abre Higgsfield y Midjourney con tu sesión
- [ ] Google Sheets conectado

Cuando todo esté marcado, dile a Claude: **"Empieza el hito 0"**.
