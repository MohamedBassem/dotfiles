-- Key bindings, mirroring ../../tmux/tmux.conf.

-- Prefix: Ctrl+B, pressed twice sends a literal Ctrl+B.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

rex.bind("ctrl+b>r", "client.config.reload")
rex.bind("ctrl+b>shift+r", "client.config.reload") -- R, as in herdr

-- Paste
rex.bind("ctrl+b>ctrl+p", "paste_clipboard")
rex.bind("ctrl+b>]", "paste_clipboard")

-- Tabs (tmux windows)
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>ctrl+l", "client.tab.next")
rex.bind("ctrl+b>ctrl+h", "client.tab.previous")
rex.bind("ctrl+b>,", "client.tab.rename")
rex.bind("ctrl+b>shift+7", "client.tab.close") -- &
rex.bind("ctrl+b>shift+t", "client.tab.rename") -- T, as in herdr
rex.bind("ctrl+b>shift+x", "client.tab.close") -- X, as in herdr
for i = 1, 9 do
	rex.bind("ctrl+b>" .. i, "client.tab.goto", { index = i })
end

-- Splits, Vim style plus the swapped " and % from tmux.conf.
rex.bind("ctrl+b>v", "split_here", { direction = "horizontal" })
rex.bind("ctrl+b>shift+'", "split_here", { direction = "horizontal" }) -- "
rex.bind("ctrl+b>-", "split_here", { direction = "vertical" })
rex.bind("ctrl+b>shift+5", "split_here", { direction = "vertical" }) -- %

-- Panes
rex.bind("ctrl+b>h", "navigate", { direction = "left" })
rex.bind("ctrl+b>j", "navigate", { direction = "down" })
rex.bind("ctrl+b>k", "navigate", { direction = "up" })
rex.bind("ctrl+b>l", "navigate", { direction = "right" })
rex.bind("ctrl+b>o", "pane.focus_next")
rex.bind("ctrl+b>tab", "pane.focus_next") -- as in herdr
rex.bind("ctrl+b>shift+tab", "pane.focus_previous")
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>x", "pane.close")

-- Sessions (closest thing to the tmux-sessionizer picker on prefix f)
rex.bind("ctrl+b>f", "session.switch")
rex.bind("ctrl+b>s", "session.switch")
rex.bind("ctrl+b>shift+4", "session.rename") -- $
rex.bind("ctrl+b>shift+n", "session.new") -- N, as in herdr
rex.bind("ctrl+b>w", "session.switch") -- as in herdr
rex.bind("ctrl+b>shift+w", "session.rename") -- W, as in herdr
rex.bind("ctrl+b>shift+d", "session.close") -- D, as in herdr

rex.bind("ctrl+b>\\", "popup_shell")
rex.bind("ctrl+b>space", "thumbs")

-- UI
rex.bind("ctrl+b>b", "client.sidebar.toggle") -- as in herdr
rex.bind("ctrl+b>shift+/", "client.palette.toggle") -- ?, herdr's help
