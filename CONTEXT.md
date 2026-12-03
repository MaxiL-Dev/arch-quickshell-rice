# Contexto del Proyecto: Arch Linux + Hyprland (Lua) + Quickshell Rice

## 1. Objetivo General
Desarrollar un rice completo, modular y reproducible en Arch Linux migrando desde un stack tradicional (Waybar, Wofi/Rofi, SwayNC, etc.) hacia **Hyprland + Quickshell (Qt6 / QML)**.

El desarrollo y testing se realiza en esta VM de Arch Linux. Al finalizar, todo debe poder replicarse de forma idempotente en máquinas reales mediante un repositorio de GitHub (`~/arch-quickshell-rice`) usando **GNU Stow** y `./install.sh`, con soporte limpio para tres perfiles de hardware:
- `vm`: esta VM en VMware Workstation Pro (entorno de desarrollo).
- `desktop`: PC de escritorio principal (aceleración GPU completa, sin batería).
- `laptop`: notebook (detección automática de batería en QML, `brightnessctl`, touchpad, `power-profiles-daemon` y Bluetooth).

## 2. Entorno Actual de la VM
- **Host:** Windows corriendo **VMware Workstation Pro** (UEFI, red NAT, aceleración 3D SVGA3D activada).
- **Usuario / IP / Repo:** `mazi@mazi` | IP `192.168.174.128` | Repo en `~/arch-quickshell-rice`.
- **Snapshots existentes en VMware:**
  - `01-arch-clean`: Arch minimal + PipeWire + NetworkManager + SSH + `git` + `base-devel` (se usará al final para prueba destructiva de `./install.sh`).
  - `02-hypr-base`: base con Hyprland funcionando.
- **Autostart de sesión:** `~/.bash_profile` inicia `Hyprland` automáticamente en `tty1`.
- **Versiones instaladas relevantes:**
  - `hyprland 0.57.2-2`
  - `quickshell 0.3.2-1`
  - `qt6-* 6.12.1-1` (`qt6-declarative`, `qt6-svg`, `qt6-imageformats`, `qt6-5compat`)
  - `pipewire 1.6.12`, `wireplumber 0.5.19`, `upower 1.91.5`, `networkmanager 1.58.1`
  - `open-vm-tools 13.1.10`, `mesa 26.3.1`
  - `foot 1.28.0`, `stow 2.4.1`, `jq`, `curl`, `ttf-jetbrains-mono-nerd`, `noto-fonts-emoji`

## 3. Hallazgos Técnicos Críticos (NO romper ni revertir)
1. **Hyprland 0.57 usa configuración exclusivamente en Lua (`~/.config/hypr/hyprland.lua`)** — el formato `.conf` está eliminado.
   - API real verificada en este sistema:
     - `hl.config({ ... })`
     - `hl.env("VAR", "VAL")`
     - `hl.bind("SUPER + Q", hl.dsp.exec_cmd(terminal))`
     - `hl.on("hyprland.start", function() hl.exec_cmd(...) end)`
   - Los comandos vía `hyprctl dispatch` evalúan expresiones Lua, ej.:
     `hyprctl dispatch 'hl.dsp.exec_cmd("foot")'`
   - Stubs oficiales disponibles en `/usr/share/hypr/stubs`.
   - Terminal configurada: `foot` (ya reemplazada en `hyprland.lua`). La tecla `Super` funciona correctamente en VMware.
2. **Fix gráfico obligatorio SOLO para VMware en Quickshell:**
   - Correr `qs` sin variables crashea con `wl_surface...attach: Invalid argument` por el backend EGL/SVGA3D de VMware.
   - **Solución verificada:** `QT_QUICK_BACKEND=software qs` levanta la barra sin crashear.
   - Esta variable y `cursor = { no_hardware_cursors = 1 }` deben vivir **únicamente en `profiles/vm.lua`**, nunca en `desktop.lua` ni `laptop.lua`.
3. **Paquetes de VMware:**
   - NO agregar `xf86-video-vmware` (no existe en los repos oficiales y no se usa en Wayland). Solo `open-vm-tools` y `mesa` en `packages/pacman-vm.txt`.
4. **Bug conocido con GNU Stow y backups:**
   - Usar siempre `stow --no-folding`.
   - En `install.sh`, `backup_if_real` debe verificar con `realpath` que el archivo destino **no resuelva dentro de `$REPO_DIR`** antes de renombrarlo a `*.bak-*` (anteriormente renombró `shell.qml` dentro del propio repo y rompió Quickshell).
5. **Compatibilidad Windows / Git:**
   - Mantener `.gitattributes` forzando `eol=lf` en `*.sh`, `*.qml`, `*.lua`.
   - Mantener `.gitignore` excluyendo `**/.qmlls.ini`, `dotfiles/hypr/.config/hypr/host.lua` y `*.bak-*`.

## 4. Estructura Actual del Repositorio

    ~/arch-quickshell-rice/
    ├── install.sh
    ├── .gitignore
    ├── .gitattributes
    ├── packages/
    │   ├── pacman-base.txt
    │   ├── pacman-vm.txt
    │   ├── pacman-desktop.txt
    │   └── pacman-laptop.txt
    ├── profiles/
    │   ├── vm.lua
    │   ├── desktop.lua
    │   └── laptop.lua
    └── dotfiles/
        ├── hypr/.config/hypr/hyprland.lua
        └── quickshell/.config/quickshell/
            ├── shell.qml
            ├── config/Theme.qml           # Singleton + FileView para ~/.cache/quickshell/colors.json
            ├── services/SystemInfo.qml    # UPower.displayDevice.isLaptopBattery (desktop vs laptop)
            └── modules/bar/
                ├── Bar.qml                # Multi-monitor con Variants + Loader condicional para Battery
                └── widgets/
                    ├── Workspaces.qml
                    ├── Clock.qml
                    └── Battery.qml

## 5. Tareas Inmediatas (Estado Actual con Errores Pendientes)
1. **Arreglar `./install.sh`:** actualmente falla con `./install.sh: line 54: syntax error near unexpected token '>'`. Corregir la sintaxis, validar con `bash -n install.sh`, asegurar que `backup_if_real` nunca toque archivos que apunten a `$REPO_DIR`, y ejecutar `./install.sh` sin errores.
2. **Verificar archivos y symlinks de Quickshell:** confirmar que `shell.qml` (y el resto de `.qml`) existan en el repo sin restos `.bak-*` y estén correctamente enlazados con `stow --no-folding` en `~/.config/quickshell/`.
3. **Verificar autostart de Quickshell en `hyprland.lua`:** asegurar que `hyprland.lua` cargue `~/.config/hypr/host.lua` (symlink a `profiles/vm.lua`) y ejecute Quickshell dentro de `hl.on("hyprland.start", ...)` usando `QT_QUICK_BACKEND=software` en perfil `vm`. Confirmar que `hyprctl configerrors` devuelva vacío y que la barra aparezca automáticamente al iniciar sesión.
4. **Validar interactividad en `Workspaces.qml`:** comprobar que hacer clic en un workspace funcione en Hyprland 0.57.2 (si `Hyprland.dispatch("workspace " + wsId)` falla por el cambio a Lua, actualizarlo a la sintaxis compatible).

## 6. Próximos Hitos del Rice (una vez estable la base)
1. Sumar módulos esenciales a Quickshell manteniendo arquitectura modular:
   - Control de volumen/audio nativo (`Quickshell.Services.Pipewire`) + OSD.
   - Control de brillo condicional para `laptop` (`brightnessctl`) + perfiles de energía.
   - Red y bandeja del sistema (`StatusNotifierItem`).
   - Launcher de aplicaciones nativo en QML con `IpcHandler` (bindeado a `Super + R` en `hyprland.lua`, reemplazando Wofi/Rofi).
   - Centro de notificaciones / panel de control (reemplazando SwayNC).
   - Integración de paletas dinámicas (`pywal` o `matugen` escribiendo `~/.cache/quickshell/colors.json` con hot-reload en `Theme.qml`).
2. Pulir `profiles/desktop.lua` y `profiles/laptop.lua` (sin hardcodear usuario `mazi` ni monitores de VM en archivos compartidos).
3. Preparar README, primer commit limpio y validación destructiva desde el snapshot `01-arch-clean`.

## 7. Reglas Operativas para el Agente
- Para ejecutar `hyprctl` desde SSH o fuera de la sesión gráfica, exportar primero:

    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    export HYPRLAND_INSTANCE_SIGNATURE="$(ls -1 "$XDG_RUNTIME_DIR/hypr" | head -n 1)"

- Siempre validar scripts Bash con `bash -n` antes de ejecutarlos.
- Siempre validar cambios de Hyprland con `hyprctl configerrors`.
- Nunca poner workarounds de VMware (`QT_QUICK_BACKEND=software`, `no_hardware_cursors`, `Virtual-1`) fuera de `profiles/vm.lua`.
