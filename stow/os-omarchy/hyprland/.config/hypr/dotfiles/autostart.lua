-- Shared Omarchy 4 autostart additions.

-- User wrappers must take precedence over stock Omarchy commands.
local home = os.getenv("HOME")
local user_bin = home .. "/.local/bin"
local script_bin = home .. "/bin"
local kept = { user_bin, script_bin }
for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
  if entry ~= user_bin and entry ~= script_bin then table.insert(kept, entry) end
end
hl.env("PATH", table.concat(kept, ":"))

o.exec_on_start("omarchy-quick-surfaces-daemon")

require("default.hypr.require_optional").module("hypr.profile")
