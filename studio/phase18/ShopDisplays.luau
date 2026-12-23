--!nonstrict
-- Connects a physical shop to the authoritative view, by product id. The PHYSICAL order decides the
-- order of products on screen and of the camera; stock, price and status always come from the server.
-- Client-safe and read only. Two layouts:
--   Claude 1's shops: Shop_<Biome>.Sections.<section>.<slot> { order, defaultProductId }, .Products.<slot>
--   MerchantId attribute + Displays.<part> { ProductId, order? }
local Workspace = game:GetService("Workspace")
local Displays = {}

function Displays.find(merchantId: string, biome: string): Instance?
	for _, model in Workspace:GetChildren() do
		-- The merchant himself carries the same attribute: only a model with shelves is a shop.
		if model:GetAttribute("MerchantId") == merchantId and (model:FindFirstChild("Sections") or model:FindFirstChild("Displays")) then return model end
	end
	return Workspace:FindFirstChild("Shop_" .. biome)
end

-- Slots from first to last: { id (product id or registry id), order, slot, model? }
function Displays.read(shop: Instance): { any }
	local out = {}
	local sections, products, flat = shop:FindFirstChild("Sections"), shop:FindFirstChild("Products"), shop:FindFirstChild("Displays")
	if sections then
		for _, section in sections:GetChildren() do
			for _, slot in section:GetChildren() do
				table.insert(out, { id = slot:GetAttribute("defaultProductId"), order = slot:GetAttribute("order"), slot = slot,
					model = products and products:FindFirstChild(slot.Name) })
			end
		end
	elseif flat then
		for _, slot in flat:GetChildren() do
			table.insert(out, { id = slot:GetAttribute("ProductId"), order = slot:GetAttribute("order"), slot = slot })
		end
	end
	table.sort(out, function(a, b)
		local x, y = tonumber(a.order) or math.huge, tonumber(b.order) or math.huge
		if x ~= y then return x < y end
		return a.slot.Name < b.slot.Name
	end)
	return out
end

-- Returns the view with its products in physical order. Each gets displayOrder and, when it has one,
-- display (slot part), displayModel, and camera / look (the slot's Attachments: where the shop camera
-- stands and what it looks at). Shop.Blockers is invisible: leave it out of camera obstruction queries. A product without a display stays buyable, at the end.
-- Second result: problems, for the log. `view` itself is not changed.
function Displays.arrange(view: any, shop: Instance?): (any, { string })
	local problems, products, placed = {}, {}, {}
	local function place(product: any, display: any?)
		local p = table.clone(product)
		p.displayOrder = #products + 1
		p.display, p.displayModel = display and display.slot, display and display.model
		p.camera, p.look = display and display.slot:FindFirstChild("Camera"), display and display.slot:FindFirstChild("Look")
		placed[product.productId] = true
		table.insert(products, p)
	end
	for _, display in if shop then Displays.read(shop) else {} do
		local match
		for _, product in view.products do
			if display.id == product.productId or display.id == product.registryId then match = product break end
		end
		if not match then
			table.insert(problems, `{display.slot.Name}: {display.id} is not sold here`)
		elseif placed[match.productId] then
			table.insert(problems, `{display.slot.Name}: second display of {display.id}`)
		else
			place(match, display)
		end
	end
	for _, product in view.products do
		if not placed[product.productId] then
			if shop then table.insert(problems, `{product.productId}: no display`) end
			place(product)
		end
	end
	local out = table.clone(view)
	out.products, out.shop = products, shop
	return out, problems
end

return Displays
