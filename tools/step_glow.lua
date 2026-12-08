-- Turns a soft glow (partial transparency from the prototype's blur filters) into hard pixel steps, in the
-- Aseprite source itself (owner, 2026-12-08: stepped glows). Params:
--   file   the .aseprite source       layer  the layer's name
--   n      steps of the layer's strongest partial alpha (opaque pixels stay)
--   mode   rings: each pixel rounds down to its step (a halo becomes rings)
--          round: to the nearest step (a small glow keeps its size)
--          dither: the step below or above by a 4x4 ordered pattern, keeping the average (a haze becomes a
--                  pixel texture)
-- aseprite -b --script-param file=art/src/stillglass.aseprite --script-param layer=moon
--   --script-param n=4 --script-param mode=rings --script tools/step_glow.lua
local p = app.params
local n = tonumber(p.n)
local bayer = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
local spr = app.open(p.file)
local layer
for _, l in ipairs(spr.layers) do
  if l.name == p.layer then layer = l end
end
assert(layer, "no layer " .. p.layer)
local pc = app.pixelColor
for _, cel in ipairs(layer.cels) do
  local img = cel.image:clone()
  local amax = 0
  for it in img:pixels() do
    local a = pc.rgbaA(it())
    if a < 255 and a > amax then amax = a end
  end
  if amax > 0 then
    local step = amax / n
    for it in img:pixels() do
      local px = it()
      local a = pc.rgbaA(px)
      if a > 0 and a < 255 then
        local v = a / step
        local k
        if p.mode == "round" then
          k = math.floor(v + 0.5)
        else
          k = math.floor(v)
          if p.mode == "dither" then
            local x, y = it.x + cel.position.x, it.y + cel.position.y
            if (v - k) * 16 > bayer[y % 4 + 1][x % 4 + 1] + 0.5 then k = k + 1 end
          end
        end
        k = math.min(n, k)
        if k > 0 then
          it(pc.rgba(pc.rgbaR(px), pc.rgbaG(px), pc.rgbaB(px), math.floor(k * step)))
        else
          it(pc.rgba(0, 0, 0, 0))
        end
      end
    end
    cel.image = img
  end
end
spr:saveAs(p.file)
