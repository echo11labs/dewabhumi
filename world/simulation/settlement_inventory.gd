class_name SettlementInventory
extends RefCounted


static func make(capacity: int, stock: Dictionary = {}, allowed: Array = []) -> Dictionary:
	return {"capacity":capacity,"stock":stock.duplicate(),"allowed":allowed.duplicate()}


static func total(inventory: Dictionary) -> int:
	var sum := 0
	for quantity: int in inventory.stock.values():
		sum += quantity
	return sum


static func quantity(inventory: Dictionary, kind: String) -> int:
	var stock: Dictionary = inventory.get("stock",{})
	return stock.get(kind,0)


static func room(inventory: Dictionary, kind: String) -> int:
	if inventory.is_empty() or (not inventory.allowed.is_empty() and kind not in inventory.allowed):
		return 0
	return maxi(0,int(inventory.capacity)-total(inventory))


static func change(inventory: Dictionary, kind: String, amount: int) -> bool:
	var current := quantity(inventory,kind)
	if inventory.is_empty() or amount>room(inventory,kind) or current+amount<0:
		return false
	if current+amount==0:
		inventory.stock.erase(kind)
	else:
		inventory.stock[kind] = current+amount
	return true


static func transfer(source: Dictionary, target: Dictionary, kind: String, requested: int) -> int:
	var amount := mini(requested,mini(quantity(source,kind),room(target,kind)))
	if amount<=0:
		return 0
	change(source,kind,-amount)
	change(target,kind,amount)
	return amount
