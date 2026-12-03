-- Perfil para VM en VMware Workstation Pro
-- Mantiene software rendering y cursor por software exclusivamente en VM.
-- En ~/.config/quickshell/settings.json podés activar "reducedMotion": true para máxima fluidez.
hl.config({
    cursor = {
        no_hardware_cursors = 1,
    },
})

return {
    qs_cmd = "env QT_QUICK_BACKEND=software qs",
}
