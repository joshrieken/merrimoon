-- Adds a PNG to an Aseprite source as a new layer (named after the PNG), or replaces that layer's picture.
--   aseprite -b --script-param src=art/src/x.aseprite --script-param png=PATH --script-param name=LAYER
--     --script tools/art/add_layer.lua
local spr = Sprite{ fromFile = app.params["src"] }
local name = app.params["name"]
local layer = nil
for _, l in ipairs(spr.layers) do if l.name == name then layer = l end end
if layer == nil then
  layer = spr:newLayer()
  layer.name = name
end
local img = Image{ fromFile = app.params["png"] }
spr:newCel(layer, 1, img, Point(0, 0))
spr:saveAs(app.params["src"])
