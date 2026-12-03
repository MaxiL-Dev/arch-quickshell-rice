-- Perfil para PC de escritorio (aceleración GPU completa, sin batería)
-- Definí acá tus monitores y variables de GPU cuando despliegues en tu PC.
-- Ejemplos:
-- hl.monitor({ output = "DP-1", mode = "1920x1080@144", position = "0x0", scale = 1 })
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")

hl.config({
    misc = {
        vrr = 1,
    },
})

return {
    qs_cmd = "qs",
}
