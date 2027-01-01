-- Valanior has runes instead of glyphs. This adaptation does not load GlyphFrame.
local T = Talented
function T:ToggleGlyphFrame()
    if self.Runes then self.Runes.Open() end
end
T.OpenGlyphFrame = T.ToggleGlyphFrame
