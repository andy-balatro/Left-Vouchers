-- Shows the run's redeemed vouchers as small cards down the left margin, from the top, so they
-- can be seen at a glance (e.g. on stream). Left Tags stacks skip tags up the same margin from
-- the bottom. An upgraded voucher sits on its base one, and when the column would run into the
-- tags, the vouchers overlap to fit.

-- Lovely appends this to the game's main.lua, so the block keeps these locals out of the
-- game's and other mods' way.
do
  LeftVouchers = {}

  -- The width of a tag in Left Tags, and its column: the HUD's left edge is at -0.7.
  local VOUCHER_W = 0.6
  local LEFT = -1.4
  -- Where an upgrade sits on its base voucher.
  local UPGRADE_X, UPGRADE_Y = 0.07, 0.14
  local GAP = 0.05
  -- How much of a voucher still shows when the column is crowded.
  local MIN_STEP = 0.15

  -- Whether a run is going, between Game:start_run and Game:delete_run.
  local running = false
  -- The keys in G.GAME.left_vouchers.
  local in_order = {}
  -- { area, cards = { [key] = card }, slots = { { card, ... }, ... } } while the column shows.
  local column

  local function voucher_h()
    return VOUCHER_W * G.CARD_H / G.CARD_W
  end

  -- The room's own coordinates start below the letterbox margin.
  local function window_top()
    return -G.ROOM_ORIG.y
  end

  local function window_bottom()
    return love.graphics.getHeight() / (G.TILESIZE * G.TILESCALE) - G.ROOM_ORIG.y
  end

  -- Order -------------------------------------------------------------------------

  -- Follows G.GAME.used_vouchers as vouchers come in: from the shop, a tag, the deck or a
  -- challenge. The order they came in is kept in G.GAME, so it's saved with the run. It's kept
  -- while the column is off too, so turning it back on shows them in order. Returns whether
  -- the order changed.
  local function update_order()
    local used = G.GAME.used_vouchers
    local order = G.GAME.left_vouchers
    local changed = false

    -- Vanilla never takes a voucher back, but a mod might.
    for i = #order, 1, -1 do
      if not used[order[i]] then
        in_order[order[i]] = nil
        table.remove(order, i)
        changed = true
      end
    end

    local new
    for key, is_used in pairs(used) do
      if is_used and not in_order[key] and G.P_CENTERS[key] then
        new = new or {}
        new[#new + 1] = key
      end
    end
    if new then
      -- Several at once (a deck's, a challenge's) go in the game's order.
      table.sort(new, function(a, b) return G.P_CENTERS[a].order < G.P_CENTERS[b].order end)
      for _, key in ipairs(new) do
        order[#order + 1] = key
        in_order[key] = true
      end
      changed = true
    end

    return changed
  end

  -- Tooltips ----------------------------------------------------------------------

  -- The game opens a card's tooltip above or below it, which is off screen this close to the
  -- window's edge. It goes to the right instead.
  local function align_popup(card)
    local config = Card.align_h_popup(card)
    config.type = "cr"
    config.offset = { x = 0.1, y = 0 }
    return config
  end

  -- A tooltip centred on a voucher near the top or bottom runs out of the window. Its height is
  -- only known once it's made, so it's made again, moved back in. Removing a tooltip also
  -- removes the objects in its definition (its name's and badge's text), so the new one is made
  -- from scratch: one made from the old definition would crash the game.
  local function hover(card)
    Card.hover(card)
    local popup = card.children.h_popup
    if not popup then return end
    local top = card.T.y + card.T.h / 2 - popup.T.h / 2
    local shift = math.max(window_top() + 0.1 - top, 0)
    shift = math.min(shift, window_bottom() - 0.1 - (top + popup.T.h))
    if shift == 0 then return end
    popup:remove()
    card.children.h_popup = nil
    card.ability_UIBox_table = card:generate_UIBox_ability_table()
    card.config.h_popup = G.UIDEF.card_h_popup(card)
    card.config.h_popup_config = card:align_h_popup()
    card.config.h_popup_config.offset.y = shift
    Node.hover(card)
  end

  -- The column --------------------------------------------------------------------

  -- An upgrade's family is the voucher it needs.
  local function family_of(key)
    local requires = G.P_CENTERS[key].requires
    return requires and requires[1] or key
  end

  -- One slot per family, in the order they were first redeemed, the base voucher first. Later
  -- cards draw over earlier ones, so an upgrade covers its base and a slot the one above it.
  local function update_slots()
    local slots, slot_of = {}, {}
    for _, key in ipairs(G.GAME.left_vouchers) do
      local card = column.cards[key]
      if card then
        local family = family_of(key)
        local slot = slot_of[family]
        if not slot then
          slot = {}
          slot_of[family] = slot
          slots[#slots + 1] = slot
        end
        slot[#slot + 1] = card
      end
    end

    local area = column.area
    area.cards = {}
    for _, slot in ipairs(slots) do
      table.sort(slot, function(a, b) return a.config.center.order < b.config.center.order end)
      for _, card in ipairs(slot) do area.cards[#area.cards + 1] = card end
    end
    area:set_ranks()
    column.slots = slots
  end

  -- Run every frame: the tags below come and go, and the window can be resized. Cards slide to
  -- where they're put.
  local function place_column()
    local slots = column.slots
    if #slots == 0 then return end
    local h = voucher_h()

    local top = window_top() + 0.1
    -- Left Tags stacks the tags up from the room's bottom edge. Collapsed ones are hidden.
    local bottom = G.ROOM.T.h
    if LeftTags and G.HUD_tags then
      for _, box in ipairs(G.HUD_tags) do
        if not box.left_tags_hidden then bottom = math.min(bottom, box.T.y) end
      end
    end
    bottom = bottom - GAP

    -- How far each slot is from the next. If they don't fit, they all shrink by the same
    -- factor, so the last slot's bottom lands on the tags.
    local function slot_h(slot) return h + (#slot - 1) * UPGRADE_Y end
    local steps = 0
    for i = 1, #slots - 1 do steps = steps + slot_h(slots[i]) + GAP end
    local space = bottom - top - slot_h(slots[#slots])
    local factor = (steps > space and steps > 0) and space / steps or 1

    local y = top
    for _, slot in ipairs(slots) do
      for j, card in ipairs(slot) do
        card.T.x = LEFT + (j - 1) * UPGRADE_X
        card.T.y = y + (j - 1) * UPGRADE_Y
        -- A new card appears in its place rather than sliding there.
        if card.left_vouchers_new then
          card.VT.x, card.VT.y = card.T.x, card.T.y
          card.left_vouchers_new = nil
        end
      end
      y = y + math.max((slot_h(slot) + GAP) * factor, MIN_STEP)
    end
  end

  local function add_card(key, materialize)
    local card = Card(LEFT, window_top(), VOUCHER_W, voucher_h(), nil, G.P_CENTERS[key], {
      bypass_discovery_center = true,
      bypass_discovery_ui = true,
      bypass_lock = true,
    })
    card.align_h_popup = align_popup
    card.hover = hover
    card.left_vouchers_new = true
    column.area:emplace(card)
    column.cards[key] = card
    -- The game's redeem has its own sounds.
    if materialize then card:start_materialize(nil, true) end
  end

  -- Makes a card for each voucher in the order, and removes the ones that left it. New ones
  -- fade in when materialize is set.
  local function update_cards(materialize)
    local wanted = {}
    for _, key in ipairs(G.GAME.left_vouchers) do
      if G.P_CENTERS[key] then
        wanted[key] = true
        if not column.cards[key] then add_card(key, materialize) end
      end
    end
    for key, card in pairs(column.cards) do
      if not wanted[key] then
        card:remove()
        column.cards[key] = nil
      end
    end
    update_slots()
  end

  local function show_column()
    if column or not running then return end
    local area = CardArea(LEFT, window_top(), VOUCHER_W, voucher_h(), {
      type = "title_2",
      highlight_limit = 0,
      card_w = VOUCHER_W,
    })
    -- Cards are placed by place_column.
    area.align_cards = function() end
    -- A title_2 area lets its cards be dragged.
    area.set_ranks = function(self)
      CardArea.set_ranks(self)
      for _, card in ipairs(self.cards) do card.states.drag.can = false end
    end
    column = { area = area, cards = {}, slots = {} }
    update_cards(false)
    place_column()
  end

  -- Removing the area removes its cards.
  local function hide_column()
    if not column then return end
    column.area:remove()
    column = nil
  end

  -- Shows or hides the column to match the setting.
  function LeftVouchers.refresh()
    if LeftVouchers.settings.enabled then show_column() else hide_column() end
  end

  -- Run lifecycle -----------------------------------------------------------------

  -- A loaded run has its order saved. Its vouchers show without fading in.
  local start_run_ref = Game.start_run
  function Game:start_run(args)
    start_run_ref(self, args)
    running = true
    G.GAME.left_vouchers = G.GAME.left_vouchers or {}
    in_order = {}
    for _, key in ipairs(G.GAME.left_vouchers) do in_order[key] = true end
    update_order()
    LeftVouchers.refresh()
  end

  -- Leaving a run removes every card and area it created, the column included.
  local delete_run_ref = Game.delete_run
  function Game:delete_run(...)
    running = false
    column = nil
    return delete_run_ref(self, ...)
  end

  local update_ref = Game.update
  function Game:update(dt)
    update_ref(self, dt)
    if not (running and G.GAME and G.GAME.used_vouchers and G.GAME.left_vouchers) then return end
    local changed = update_order()
    if column then
      if changed then update_cards(true) end
      place_column()
    end
  end
end
