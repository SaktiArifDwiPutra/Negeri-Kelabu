class_name ServiceRequestCategory
extends RefCounted
## Extensible neighborhood service request categories for Jasa Warga (Milestone A).

enum Category {
	PURCHASE_GOODS,
	REPAIR_OBJECT,
	FIND_MISSING,
	DELIVER_ITEM,
	PERSONAL_ERRAND,
	SPECIAL_REQUEST,
	SPECIAL_COMMISSION,
}

const PURCHASE_GOODS: int = Category.PURCHASE_GOODS
const REPAIR_OBJECT: int = Category.REPAIR_OBJECT
const FIND_MISSING: int = Category.FIND_MISSING
const DELIVER_ITEM: int = Category.DELIVER_ITEM
const PERSONAL_ERRAND: int = Category.PERSONAL_ERRAND
const SPECIAL_REQUEST: int = Category.SPECIAL_REQUEST
const SPECIAL_COMMISSION: int = Category.SPECIAL_COMMISSION


static func is_valid_category(value: int) -> bool:
	return value >= Category.PURCHASE_GOODS and value <= Category.SPECIAL_COMMISSION


static func is_special_category(value: int) -> bool:
	return value == Category.SPECIAL_REQUEST or value == Category.SPECIAL_COMMISSION


static func category_to_string(value: int) -> String:
	match value:
		Category.PURCHASE_GOODS:
			return "PURCHASE_GOODS"
		Category.REPAIR_OBJECT:
			return "REPAIR_OBJECT"
		Category.FIND_MISSING:
			return "FIND_MISSING"
		Category.DELIVER_ITEM:
			return "DELIVER_ITEM"
		Category.PERSONAL_ERRAND:
			return "PERSONAL_ERRAND"
		Category.SPECIAL_REQUEST:
			return "SPECIAL_REQUEST"
		Category.SPECIAL_COMMISSION:
			return "SPECIAL_COMMISSION"
		_:
			return "UNKNOWN"

