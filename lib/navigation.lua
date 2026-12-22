local navigation = {}
local pages = {}
local index = 1

function navigation.init(page_list)
    pages = page_list
    index = 1
    header:set("num_pages", #pages)
    header:set("current_page", index)
end


function navigation.current() return pages[index] end
function navigation.index() return index end
function navigation.count() return #pages end

function navigation.handle_e1(d)
  -- accumulate E1 turns; switch page once past the threshold
  if (index < #pages and d > 0) or (index > 1 and d < 0) then
    header:set("enc1n", header.enc1n + d)
  end

  if header.enc1n > 3 then
    navigation.switch_page(index + 1)
    header:set("enc1n", 0)
  elseif header.enc1n < -3 then
    navigation.switch_page(index - 1)
    header:set("enc1n", 0)
  end
end


function navigation.switch_page(new_index)
  if new_index ~= index and pages[new_index] then
    pages[index]:exit()
    index = new_index
    local page = pages[index]
    page:enter()
    page.graphic.changed = true
    params:set(ID_CURRENT_PAGE, page.name)
    header.current_page = index
    if grid_conn.active then
      grid_conn:set_current_page(new_index)
    end
  end
end

return navigation