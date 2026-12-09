-- Makes art/src/emotes.aseprite from the first-pass PNGs (tools/art/emotes.py): an 18x18 sprite, a layer per
-- emote named as its PNG. Run once; the Aseprite file is the truth after that.
--   aseprite -b --script-param dir=OUT_DIR --script tools/art/emotes_to_aseprite.lua
local dir = app.params["dir"]
local spr = Sprite(18, 18, ColorMode.RGB)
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
spr:saveAs("art/src/emotes.aseprite")
