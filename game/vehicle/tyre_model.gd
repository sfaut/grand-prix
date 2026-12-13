class_name TyreModel
extends RefCounted
## Simplified Pacejka-style tyre with combined slip.
##
## Longitudinal and lateral slips are normalized by their peak values and
## combined into one slip magnitude (similarity method). A single
## "magic formula" curve, peaking at 1, gives the force magnitude, shared
## between both directions: braking hard while turning leaves less lateral
## grip.


## Returns the tyre force in the contact patch: x along the wheel heading
## (positive pushes forward), y sideways (positive towards the wheel's left).
## [param slip_ratio] is (ω·r − v_x) / |v_x|, [param slip_tan] is v_y / |v_x|,
## [param load] is the vertical load in N.
static func force(slip_ratio: float, slip_tan: float, load: float, setup: CarSetup) -> Vector2:
	if load <= 0.0:
		return Vector2.ZERO
	var sx := slip_ratio / setup.peak_slip_ratio
	var sy := slip_tan / setup.peak_slip_angle
	var s := sqrt(sx * sx + sy * sy)
	if s < 1e-6:
		return Vector2.ZERO
	var peak := peak_force(load, setup)
	var magnitude := peak * curve(s, setup.tyre_shape)
	return Vector2(magnitude * sx / s, -magnitude * sy / s)


## Peak force for [param load]: friction coefficient falls as load rises.
static func peak_force(load: float, setup: CarSetup) -> float:
	var mu := setup.grip * (1.0 - setup.load_sensitivity * (load / setup.nominal_load - 1.0))
	return maxf(mu, setup.grip * 0.5) * load


## Normalized force curve: rises to 1 at [param s] = 1, then drops slowly.
static func curve(s: float, shape: float) -> float:
	var b := tan(PI / (2.0 * shape))
	return sin(shape * atan(b * s))
