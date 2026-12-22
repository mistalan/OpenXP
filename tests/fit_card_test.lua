-- Fit to the visible step only on click. Each anchor can have its own scale.
local ROOT = ...
local FakeWoW = dofile(ROOT .. "/tests/lib/fakewow.lua")
local t = FakeWoW.Checker("fit card")

local function newGame(saved)
    local game = FakeWoW.New(ROOT, { locale = "deDE", level = 35 }, saved)
    UIParent:SetSize(1280, 800)
    QuickJoinToastButton = game.Widget("Button")
    QuickJoinToastButton.GetTop = function() return 320 end
    QuickJoinToastButton.GetEffectiveScale = function() return 0.75 end
    QuickJoinToastButton:Show()
    local OXP = game:LoadAddon()
    local guide = { name = "35-36 Arathi", group = "Test", steps = {
        { { "train", text = "Train your new spells" } },
        { { "text", text = string.rep("Look for the three enemies by the camp. ", 15) },
          { "collect", item = 98765, count = 8, text = "Supplies" } },
    } }
    OXP.AddGuides({ file = "fit", guide })
    game:Login()
    OXP.Card.frame.GetEffectiveScale = function() return 1.25 end
    return game, OXP, guide
end

local game, OXP, guide = newGame()
local card = OXP.Card
OXP.Engine.Load(guide, 1)
card.Refresh(true)
t.eq(OXP.settings.cardPos, nil, "loading a guide does not move the card")
local fit = card.bar.fit:GetScript("OnClick")
card.bar.fit:GetScript("OnEnter")(card.bar.fit)
t.eq(GameTooltip:GetText(), "Guide über dem Geselligkeitssymbol einpassen", "localized tooltip")
fit()
local small = card.width * card.height
t.ok(not card.overflow and card.viewHeight >= card.contentHeight, "short step fits")
local pos = OXP.settings.cardPos
t.ok(pos[1] == "BOTTOMLEFT" and pos[2] == "BOTTOMLEFT" and pos[3] == 0, "left of the screen")
t.ok(math.abs(pos[4] - (320 * 0.75 + 6) / 1.25) < 0.01, "just above the social button")
OXP.Engine.Load(guide, 2)
card.Refresh(true)
t.eq(card.width * card.height, small, "step changes keep the chosen size")
fit()
t.ok(card.width * card.height > small, "long step gets more room")
t.ok(not card.overflow and card.contentHeight <= card.viewHeight and card.blocks[1].lines[1].barBg:IsShown(),
    "wrapped text and progress bar fit")
local w, h = card.width, card.height
fit()
t.ok(card.width == w and card.height == h, "repeat click")

local again, restored = newGame(game:SavedVariables())
local c = restored.Card
t.ok(c.width == w and c.height == h, "size survives a reload")
local point, parent, rel, x, y = c.frame:GetPoint()
t.ok(point == "BOTTOMLEFT" and parent == UIParent and rel == point and x == 0 and y == pos[4], "position survives a reload")
QuickJoinToastButton:Hide()
FriendsMicroButton = again.Widget("Button")
FriendsMicroButton.GetTop = function() return 580 end
FriendsMicroButton:Show()
UIParent:SetWidth(500)
fit = c.bar.fit:GetScript("OnClick")
restored.settings.lockFrames = true
c.Refresh(true)
fit()
t.ok(not c.bar.fit:IsShown() and c.width == w and c.height == h, "locked frames stay put")
restored.settings.lockFrames = false
c.Refresh(true)
fit()
local bottom = restored.settings.cardPos[4]
t.eq(bottom, (580 + 6) / 1.25, "fallback to friends button")
t.ok(c.width <= 400 and bottom + c.height <= 640, "fits on a smaller screen")
t.ok(c.overflow and c.expanded and c.maxScroll > 0, "very long content can scroll immediately")
for _, width in ipairs({ 200, 360, 400 }) do
    c.width = width
    c.Refresh(true)
    local middle = c.bar.find
    t.ok(6 * c.bar.fit:GetWidth() + middle:GetWidth() + 44 <= width, "toolbar fits at width " .. width)
    t.ok(not middle.label:IsShown() or middle.label:GetStringWidth() + 40 <= middle:GetWidth(),
        "localized caption fits at width " .. width)
end
t.eq(#game.errors + #again.errors, 0, "no Lua errors")
return t.fails
