class_name ServiceRewardData
extends Resource
## Data-driven reward payload entry for Jasa Warga service requests (Milestone A data definition only).
## Unresolved economic amounts default to 0 / TBD and must be configured per asset/campaign.

enum RewardType {
	MONEY,
	ITEM,
	FOOD,
	SHOP_DISCOUNT,
	OTHER,
	ACCESS_VOUCHER,
}

@export var reward_type: RewardType = RewardType.MONEY
@export_range(0, 9999999, 1) var amount: int = 0
@export var item_id: StringName = &""
@export_range(0, 99, 1) var item_quantity: int = 1
@export var discount_target_shop_id: StringName = &""
## Optional ItemData.Category restriction (-1 = any category).
@export var discount_target_category: int = -1
@export_range(0.0, 1.0, 0.01) var discount_percent: float = 0.0
@export_range(0, 99, 1) var discount_uses: int = 0
@export var discount_unlimited_uses: bool = false
@export_range(0, 365, 1) var discount_valid_days: int = 0
@export var access_voucher_id: StringName = &""
@export var access_target_id: StringName = &""
@export_range(0, 365, 1) var access_valid_days: int = 7
@export var notes: String = ""


static func validate_discount_params(
	target_shop_id: StringName,
	pct: float,
	uses: int,
	valid_days: int,
	unlimited_uses: bool,
	target_category: int = -1
) -> Dictionary:
	var errors: Array[String] = []
	if target_shop_id.is_empty():
		errors.append("SHOP_DISCOUNT reward requires discount_target_shop_id.")
	if target_category < -1 or target_category > int(ItemData.Category.MATERIAL):
		errors.append("SHOP_DISCOUNT discount_target_category must be -1 or a valid ItemData.Category.")
	if is_nan(pct) or is_inf(pct) or pct <= 0.0 or pct > 1.0:
		errors.append("SHOP_DISCOUNT reward discount_percent must be in (0.0, 1.0].")
	if valid_days < 0:
		errors.append("SHOP_DISCOUNT valid_days cannot be negative.")
	if uses < 0:
		errors.append("SHOP_DISCOUNT uses cannot be negative.")
	elif unlimited_uses:
		if uses != 0:
			errors.append("SHOP_DISCOUNT unlimited voucher cannot also define positive discount_uses.")
	elif uses <= 0:
		errors.append("SHOP_DISCOUNT finite voucher requires discount_uses >= 1.")
	return {
		"valid": errors.is_empty(),
		"errors": errors,
	}


static func validate_access_voucher_params(
	p_voucher_id: StringName,
	p_target_id: StringName,
	p_valid_days: int
) -> Dictionary:
	var errors: Array[String] = []
	if p_voucher_id.is_empty():
		errors.append("ACCESS_VOUCHER reward requires a non-empty access_voucher_id.")
	if p_target_id.is_empty():
		errors.append("ACCESS_VOUCHER reward requires a non-empty access_target_id.")
	if p_valid_days < 0:
		errors.append("ACCESS_VOUCHER valid_days cannot be negative.")
	return {
		"valid": errors.is_empty(),
		"errors": errors,
	}


func validate_data() -> Dictionary:
	var errors: Array[String] = []
	match reward_type:
		RewardType.MONEY:
			if amount < 0:
				errors.append("MONEY reward amount cannot be negative.")
		RewardType.ITEM, RewardType.FOOD:
			if item_id.is_empty():
				errors.append("ITEM/FOOD reward requires a non-empty item_id.")
			if item_quantity <= 0:
				errors.append("ITEM/FOOD reward requires item_quantity >= 1.")
		RewardType.SHOP_DISCOUNT:
			var disc_val: Dictionary = validate_discount_params(
				discount_target_shop_id,
				discount_percent,
				discount_uses,
				discount_valid_days,
				discount_unlimited_uses,
				discount_target_category
			)
			for err: String in disc_val.get("errors", []):
				errors.append(err)
		RewardType.ACCESS_VOUCHER:
			var acc_val: Dictionary = validate_access_voucher_params(
				access_voucher_id,
				access_target_id,
				access_valid_days
			)
			for err: String in acc_val.get("errors", []):
				errors.append(err)
		RewardType.OTHER:
			pass
		_:
			errors.append("Unknown reward_type.")

	return {
		"valid": errors.is_empty(),
		"errors": errors,
	}


func to_summary_dict() -> Dictionary:
	return {
		"reward_type": int(reward_type),
		"amount": maxi(0, amount),
		"item_id": String(item_id),
		"item_quantity": maxi(0, item_quantity),
		"discount_target_shop_id": String(discount_target_shop_id),
		"discount_target_category": discount_target_category,
		"discount_percent": clampf(discount_percent, 0.0, 1.0) if (not is_nan(discount_percent) and not is_inf(discount_percent)) else 0.0,
		"discount_uses": maxi(0, discount_uses),
		"discount_unlimited_uses": discount_unlimited_uses,
		"discount_valid_days": maxi(0, discount_valid_days),
		"access_voucher_id": String(access_voucher_id),
		"access_target_id": String(access_target_id),
		"access_valid_days": maxi(0, access_valid_days),
	}

