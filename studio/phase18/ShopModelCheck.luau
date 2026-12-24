--!nonstrict
-- Studio tool for Claude 1's shop models (docs/phase18/SHOP_PHYSICAL_INTEGRATION.md). Read only.
-- ShopModelCheck.run(model) -> list of problems, empty = ready.
-- Two layouts are accepted: the guide's (Displays) and the one Claude 1 built (Sections/<section>/<slot>
-- with `order` and `defaultProductId`, Products/<slot> with `productId`, ShopRoot, model name Shop_<Biome>).
local Merchants = require(script.Parent.MerchantRegistry)
local Catalogue = require(script.Parent.MerchantCatalogues)
local Check = {}
Check.PARTS = { "MerchantStand", "CustomerStand", "CameraStart", "NameSign", "RestockSign" }

-- Shelf order is Claude 1's choice (owner, 2026-12-22). Products must be exactly the official ones.
function Check.sections(model: Instance, merchant: any): { string }
	local out, slots, products = {}, {}, model:FindFirstChild("Products")
	for _, section in (model:FindFirstChild("Sections") :: Instance):GetChildren() do
		for _, slot in section:GetChildren() do table.insert(slots, slot) end
	end
	table.sort(slots, function(a, b) return (a:GetAttribute("order") or 0) < (b:GetAttribute("order") or 0) end)
	local have, want = {}, {}
	for _, slot in slots do
		local id = tostring(slot:GetAttribute("defaultProductId"))
		table.insert(have, id)
		local item = products and products:FindFirstChild(slot.Name)
		if not item or item:GetAttribute("productId") ~= id then table.insert(out, `{slot.Name}: no matching product model`) end
		for _, name in { "Camera", "Look", "Product" } do
			local anchor = slot:FindFirstChild(name)
			if not (anchor and anchor:IsA("Attachment")) then table.insert(out, `{slot.Name}: no {name} attachment`) end
		end
	end
	for _, p in Catalogue.catalogues[merchant.catalogueId] do table.insert(want, p.registryId) end
	local a, b = table.clone(have), table.clone(want)
	table.sort(a) table.sort(b)
	if table.concat(a, ",") ~= table.concat(b, ",") then
		table.insert(out, `products differ: has {table.concat(have, ", ")}; official {table.concat(want, ", ")}`)
	end
	for i, slot in slots do
		if slot:GetAttribute("order") ~= i then table.insert(out, `{slot.Name}: order must be {i}, is {slot:GetAttribute("order")}`) end
	end
	local sign = model:FindFirstChild("RestockSign")
	if not (sign and sign:FindFirstChild("Timer", true)) then table.insert(out, "RestockSign: no Timer label") end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not d.Anchored then table.insert(out, d:GetFullName() .. ": must be anchored") break end
	end
	return out
end

function Check.run(model: Instance): { string }
	local out = {}
	local function bad(text) table.insert(out, text) end
	local merchant = Merchants.byId[model:GetAttribute("MerchantId") or ""]
	if not merchant then
		for _, m in Merchants.byId do if model.Name == "Shop_" .. m.biome then merchant = m end end
	end
	if not merchant then return { "MerchantId attribute is missing or unknown" } end
	if model:FindFirstChild("Sections") then return Check.sections(model, merchant) end
	for _, name in Check.PARTS do
		local part = model:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then bad(name .. ": part missing") elseif not part.Anchored then bad(name .. ": must be anchored") end
	end
	local folder = model:FindFirstChild("Displays")
	if not folder then bad("Displays: folder missing") return out end
	local wanted, seen = {}, {}
	for _, p in Catalogue.catalogues[merchant.catalogueId] do wanted[p.productId] = true end
	for _, part in folder:GetChildren() do
		local id = part:GetAttribute("ProductId")
		if not part:IsA("BasePart") then bad(part.Name .. ": a display must be a BasePart") continue end
		if not wanted[id] then bad(`{part.Name}: ProductId "{id}" is not in this catalogue`) continue end
		if seen[id] then bad(id .. ": two displays") end
		seen[id] = true
		if not part.Anchored then bad(id .. ": must be anchored") end
		if part.CanCollide or part.CanTouch or part.Transparency < 1 then bad(id .. ": must be invisible, CanCollide and CanTouch off") end
	end
	for id in wanted do if not seen[id] then bad(id .. ": no display") end end
	table.sort(out)
	return out
end

return Check
