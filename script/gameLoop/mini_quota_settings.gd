class_name MiniQuotaSettings
extends Resource

@export_range(1.0, 3600.0, 1.0) var minimum_duration_seconds: float = 120.0
@export_range(1.0, 3600.0, 1.0) var maximum_duration_seconds: float = 240.0
@export_range(0.0, 1000000.0, 100.0) var minimum_balance_target: float = 2500.0
@export_range(0.0, 1000000.0, 100.0) var maximum_balance_target: float = 7000.0
@export_range(1.0, 3600.0, 1.0) var minimum_spawn_interval_seconds: float = 30.0
@export_range(1.0, 3600.0, 1.0) var maximum_spawn_interval_seconds: float = 60.0
@export_range(0.0, 1000000.0, 25.0) var minimum_mini_quota_amount: float = 250.0
@export_range(0.0, 1000000.0, 25.0) var maximum_mini_quota_amount: float = 1000.0
@export_range(1.0, 10.0, 0.1) var end_game_mini_quota_multiplier: float = 2.0
@export_range(1.0, 3600.0, 1.0) var minimum_mini_quota_deadline_seconds: float = 30.0
@export_range(1.0, 3600.0, 1.0) var maximum_mini_quota_deadline_seconds: float = 60.0

func validate() -> bool:
	if not is_finite(minimum_duration_seconds) \
	or not is_finite(maximum_duration_seconds) \
	or minimum_duration_seconds <= 0.0 \
	or minimum_duration_seconds > maximum_duration_seconds:
		push_error("Mini quota duration range must be finite, positive, and ordered.")
		return false
	if not is_finite(minimum_balance_target) \
	or not is_finite(maximum_balance_target) \
	or minimum_balance_target < 0.0 \
	or minimum_balance_target > maximum_balance_target:
		push_error("Mini quota balance range must be finite, non-negative, and ordered.")
		return false
	if not is_finite(minimum_spawn_interval_seconds) \
	or not is_finite(maximum_spawn_interval_seconds) \
	or minimum_spawn_interval_seconds <= 0.0 \
	or minimum_spawn_interval_seconds > maximum_spawn_interval_seconds:
		push_error("Mini quota spawn interval range must be finite, positive, and ordered.")
		return false
	if not is_finite(minimum_mini_quota_amount) \
	or not is_finite(maximum_mini_quota_amount) \
	or minimum_mini_quota_amount < 0.0 \
	or minimum_mini_quota_amount > maximum_mini_quota_amount:
		push_error("Mini quota payment range must be finite, non-negative, and ordered.")
		return false
	if not is_finite(end_game_mini_quota_multiplier) or end_game_mini_quota_multiplier < 1.0:
		push_error("End-game mini quota multiplier must be finite and at least 1.")
		return false
	if not is_finite(minimum_mini_quota_deadline_seconds) \
	or not is_finite(maximum_mini_quota_deadline_seconds) \
	or minimum_mini_quota_deadline_seconds <= 0.0 \
	or minimum_mini_quota_deadline_seconds > maximum_mini_quota_deadline_seconds:
		push_error("Mini quota deadline range must be finite, positive, and ordered.")
		return false
	return true

func roll_duration_seconds() -> float:
	return randf_range(minimum_duration_seconds, maximum_duration_seconds)

func roll_balance_target() -> float:
	return randf_range(minimum_balance_target, maximum_balance_target)

func roll_spawn_interval_seconds() -> float:
	return randf_range(minimum_spawn_interval_seconds, maximum_spawn_interval_seconds)

func roll_mini_quota_amount(elapsed_game_fraction: float = 0.0) -> float:
	var progression := clampf(elapsed_game_fraction, 0.0, 1.0)
	var multiplier := lerpf(1.0, end_game_mini_quota_multiplier, progression)
	return randf_range(minimum_mini_quota_amount, maximum_mini_quota_amount) * multiplier

func roll_mini_quota_deadline_seconds() -> float:
	return randf_range(minimum_mini_quota_deadline_seconds, maximum_mini_quota_deadline_seconds)
