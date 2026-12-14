class_name TyreModel
extends RefCounted
## Simplified Pacejka-style tyre with combined slip.
##
## Longitudinal and lateral slips are normalized by their peak values and
## combined into one slip magnitude (similarity method). A "magic formula"
## curve, peaking at 1, gives the force magnitude, shared between both
## directions: braking hard while turning leaves less lateral grip. The curve's
## shape blends from the longitudinal one to the lateral one with the direction
## of the slip: a tyre loses more grip spinning or locked than sliding sideways.


## Returns the tyre force in the contact patch: x along the wheel heading
## (positive pushes forward), y sideways (positive towards the wheel's left).
## [param slip_ratio] is (ω·r − v_x) / |v_x|, [param slip_tan] is v_y / |v_x|,
## [param load] is the vertical load in N, [param width] the tyre width in m.
static func force(slip_ratio: float, slip_tan: float, load: float, width: float, setup: CarSetup) -> Vector2:
	if load <= 0.0:
		return Vector2.ZERO
	var sx := slip_ratio / setup.peak_slip_ratio
	var sy := slip_tan / setup.peak_slip_angle
	var s := sqrt(sx * sx + sy * sy)
	if s < 1e-6:
		return Vector2.ZERO
	var lateral_share := sy * sy / (s * s)
	var shape := lerpf(setup.tyre_shape_longitudinal, setup.tyre_shape_lateral, lateral_share)
	var magnitude := peak_force(load, width, setup) * curve(s, shape)
	return Vector2(magnitude * sx / s, -magnitude * sy / s)


## Peak force for [param load] on a tyre [param width] wide: the friction
## coefficient falls as the load rises, less on a wider tyre.
static func peak_force(load: float, width: float, setup: CarSetup) -> float:
	var nominal := setup.nominal_load * width / setup.reference_width
	var mu := setup.grip * (1.0 - setup.load_sensitivity * (load / nominal - 1.0))
	return maxf(mu, setup.grip * 0.5) * load


## Normalized force curve: rises to 1 at [param s] = 1, then drops slowly, to
## sin(shape·π/2) far past the peak. [param shape] is kept above 1.01: at 1 the
## curve's stiffness tan(π/2) is infinite.
static func curve(s: float, shape: float) -> float:
	shape = maxf(shape, 1.01)
	var b := tan(PI / (2.0 * shape))
	return sin(shape * atan(b * s))
