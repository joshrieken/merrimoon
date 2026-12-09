-- Makes an Aseprite source from first-pass PNGs, a layer per PNG named as it: the emotes (tools/art/emotes.py,
-- 18x18, art/src/emotes.aseprite) or Odile's 48 px face (tools/art/odile48.py, art/src/odile48.aseprite). Run once;
-- the Aseprite file is the truth after that.
--   aseprite -b --script-param dir=OUT_DIR [--script-param size=48 --script-param out=art/src/odile48.aseprite]
--     --script tools/art/emotes_to_aseprite.lua
-- (A canvas that isn't square: --script-param w=18 --script-param h=10; the critters, tools/art/critters.py.)
local dir = app.params["dir"]
local size = tonumber(app.params["size"] or "18")
local w = tonumber(app.params["w"] or size)
local h = tonumber(app.params["h"] or size)
local spr = Sprite(w, h, ColorMode.RGB)
local first = spr.layers[1]
local names = {}
for _, f in ipairs(app.fs.listFiles(dir)) do
  if f:match("%.png$") and f ~= "sheet.png" and f ~= "fix.png" then table.insert(names, f) end
end
table.sort(names)
for i, f in ipairs(names) do
  local layer = (i == 1) and first or spr:newLayer()
  layer.name = f:gsub("%.png$", "")
  local img = Image{ fromFile = app.fs.joinPath(dir, f) }
  spr:newCel(layer, 1, img, Point(0, 0))
end
spr:saveAs(app.params["out"] or "art/src/emotes.aseprite")
