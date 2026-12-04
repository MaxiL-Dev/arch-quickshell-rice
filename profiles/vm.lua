-- Perfil para VM en VMware Workstation Pro
-- Mantiene software rendering, cursor por software y escala 1x exclusivamente en VM.
-- En ~/.config/quickshell/settings.json podés activar "reducedMotion": true para máxima fluidez.

local function read_preferred_drm_mode(connector)
    local f = io.open("/sys/class/drm/" .. connector .. "/modes", "r")
    if not f then return nil end
    local line = f:read("*l")
    f:close()
    if line and line:match("^%d+x%d+$") then
        return line
    end
    return nil
end

local vm_mode = read_preferred_drm_mode("card0-Virtual-1") or "1600x900@60"

hl.monitor({
    output   = "Virtual-1",
    mode     = vm_mode,
    position = "auto",
    scale    = 1,
})

-- VMware suele actualizar el modo preferido en DRM instantes después del arranque
hl.timer(function()
    local preferred = read_preferred_drm_mode("card0-Virtual-1")
    if preferred and preferred ~= vm_mode then
        vm_mode = preferred
        hl.monitor({
            output   = "Virtual-1",
            mode     = preferred,
            position = "auto",
            scale    = 1,
        })
    end
end, { timeout = 2000, type = "oneshot" })

hl.env("GSK_RENDERER", "cairo")

hl.config({
    cursor = {
        no_hardware_cursors = 1,
    },
})

return {
    qs_cmd = "env QT_QUICK_BACKEND=software qs",
}
