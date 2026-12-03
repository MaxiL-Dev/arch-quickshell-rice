-- Perfil para notebook (touchpad, brillo de pantalla, batería y perfiles de energía)
hl.config({
    input = {
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
        },
    },
})

hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("sh -c 'brightnessctl -e4 -n2 set 5%+ && qs ipc call brightness refresh || true'"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c 'brightnessctl -e4 -n2 set 5%- && qs ipc call brightness refresh || true'"), { locked = true, repeating = true })

return {
    qs_cmd = "qs",
}
