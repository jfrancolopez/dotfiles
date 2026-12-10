-- Lan Mouse 0.11 truncates high-resolution wheel deltas in its macOS backend.
-- Compensate only events posted by the local Lan Mouse receiver process so the
-- Mac's physical mouse and trackpad keep their normal LinearMouse behavior.
local remoteScrollScale = 4
local remoteVerticalReversed = true

local eventProperties = hs.eventtap.event.properties
local linearMouseSyntheticUserData = 0x534D4F4F5448
local lanMousePIDs = {}
local loggedPIDs = {}
local remoteShiftDown = false
local log = hs.logger.new("lanmouse-scroll", "info")

local function refreshLanMousePIDs()
  local output = hs.execute("/usr/bin/pgrep -x lan-mouse", true) or ""
  local current = {}
  for value in output:gmatch("%d+") do
    current[tonumber(value)] = true
  end
  lanMousePIDs = current
end

local function isLanMousePID(pid)
  if pid == nil or pid <= 0 then
    return false
  end

  if lanMousePIDs[pid] then
    return true
  end

  local app = hs.application.applicationForPID(pid)
  return app ~= nil and app:bundleID() == "de.feschber.LanMouse"
end

local function replacementScrollEvent(event)
  local horizontal = event:getProperty(eventProperties.scrollWheelEventPointDeltaAxis2)
  local vertical = event:getProperty(eventProperties.scrollWheelEventPointDeltaAxis1)
  if horizontal == 0 and vertical == 0 then
    return nil
  end

  -- newScrollEvent uses gesture direction, which is opposite the underlying
  -- CGEvent point-delta signs observed from Lan Mouse.
  local verticalFactor = remoteVerticalReversed and -remoteScrollScale or remoteScrollScale
  local horizontalOffset = -horizontal
  local verticalOffset = vertical * verticalFactor
  if remoteShiftDown then
    horizontalOffset = horizontalOffset + verticalOffset
    verticalOffset = 0
  end

  local replacement = hs.eventtap.event.newScrollEvent({
    horizontalOffset,
    verticalOffset,
  }, event:getFlags(), "pixel")
  replacement:setProperty(eventProperties.eventSourceUserData, linearMouseSyntheticUserData)
  return replacement
end

refreshLanMousePIDs()
lanMousePIDRefreshTimer = hs.timer.doEvery(5, refreshLanMousePIDs)

lanMouseScrollTap = hs.eventtap.new({
  hs.eventtap.event.types.scrollWheel,
  hs.eventtap.event.types.flagsChanged,
}, function(event)
  if event:getProperty(eventProperties.eventSourceUserData) == linearMouseSyntheticUserData then
    return false
  end

  local sourcePID = event:getProperty(eventProperties.eventSourceUnixProcessID)
  if not isLanMousePID(sourcePID) then
    return false
  end

  if event:getType() == hs.eventtap.event.types.flagsChanged then
    remoteShiftDown = event:getFlags().shift == true
    return false
  end

  local replacement = replacementScrollEvent(event)
  if replacement == nil then
    return true
  end

  if not loggedPIDs[sourcePID] then
    loggedPIDs[sourcePID] = true
    log.i(string.format("Replacing Lan Mouse scroll events from pid %d", sourcePID))
  end

  return true, { replacement }
end):start()

log.i(string.format(
  "Loaded: vertical scale=%g, reversed=%s",
  remoteScrollScale,
  tostring(remoteVerticalReversed)
))
