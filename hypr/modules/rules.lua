local suppressMaximizeRule = hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Let fullscreen Steam games tear to cut input latency.
-- This only has an effect while Game mode sets general.allow_tearing to true.
hl.window_rule({
    name  = "game-tearing",
    match = { class = "^steam_app_.*$" },

    immediate = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Layer namespaces come from WlrLayershell.namespace in the Quickshell config

hl.layer_rule({
    name  = "namecard",
    match = { namespace = "^Glassveil Shell Namecard$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "popin 85%",
})

hl.layer_rule({
    name  = "shell-glass",
    match = { namespace = "^Glassveil Shell (Wallpaper|Monitor Settings|Emoji|Clipboard|OSD|OSD Brightness|Welcome)$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "popin 85%",
})

hl.layer_rule({
    name  = "shell-glass-fullscreen",
    match = { namespace = "^Glassveil Shell (Cheatsheet|Launcher|Power|Polkit|AI|Overview)$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "fade",
})

hl.layer_rule({
    name  = "glassveil-sidebar",
    match = { namespace = "^Glassveil Shell Sidebar$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "slide right",
})

hl.layer_rule({
    name  = "glassveil-notifications",
    match = { namespace = "^Glassveil Shell (Notifications|AI Status)$" },

    no_anim = true,
})

hl.layer_rule({
    name  = "glassveil-settings",
    match = { namespace = "^Glassveil Shell Settings$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "slide left",
})

hl.layer_rule({
    name  = "glassveil-notepad",
    match = { namespace = "^Glassveil Shell Notepad$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "fade",
})

hl.layer_rule({
    name  = "glassveil-wiki",
    match = { namespace = "^Glassveil Shell Wiki$" },

    blur         = true,
    ignore_alpha = 0.05,
    animation    = "fade",
})
