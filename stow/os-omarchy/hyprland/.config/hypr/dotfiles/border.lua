-- The local preference is data only. Palette row IDs are zero-based and stable.
local home = os.getenv("HOME")
local default = "rgba(50fa7bff)"
local palette = {}
local file = io.open(home .. "/.config/hypr/dotfiles/borders.txt")
if file then
  for line in file:lines() do palette[#palette + 1] = line end
  file:close()
end

return function(id, intensity)
  if id == nil then
    local saved = io.open(home .. "/.local/state/dotfiles/border-preview")
    if not saved then return default end
    local line = saved:read("*l") or ""
    saved:close()
    local preset, strength = line:match("^(%d%d?) (%d%d?%d?)$")
    id, intensity = tonumber(preset), tonumber(strength)
  end
  if not id or not intensity or intensity > 100 or not palette[id + 1] then return default end
  local angle, stops = palette[id + 1]:match("^[^|]+|(%d+)|(.+)$")
  if not angle then return default end
  local colors = {}
  for hex in stops:gmatch("%S+") do
    if #hex ~= 8 or not hex:match("^%x+$") then return default end
    local alpha = math.floor(tonumber(hex:sub(7), 16) * intensity / 100 + 0.5)
    colors[#colors + 1] = string.format("rgba(%s%02x)", hex:sub(1, 6), alpha)
  end
  if #colors == 0 then return default end
  if #colors == 1 then return colors[1] end
  return { colors = colors, angle = tonumber(angle) }
end
