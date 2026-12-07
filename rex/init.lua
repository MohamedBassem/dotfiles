-- Rex config, mirroring the key bindings in ../tmux/tmux.conf.
-- Reload with `rex config reload` (or prefix r) and inspect with `rex keymap`.
--
-- Laid out like ../nvim: modules live in lua/ and are required from here.

-- Rex only searches the config directory itself, so add its lua/ subdirectory
-- (the first package.path entry is "<config dir>/?.lua").
local config_dir = package.path:match("^(.-)/%?%.lua")
package.path = config_dir .. "/lua/?.lua;" .. config_dir .. "/lua/?/init.lua;" .. package.path

require("actions")
require("thumbs")
require("theme")
require("keymaps")
