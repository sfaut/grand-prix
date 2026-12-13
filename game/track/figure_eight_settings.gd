class_name FigureEightSettings
extends Resource
## Settings of the figure-eight circuit: shape, bridge, road, guard rails, pillars,
## ground.
##
## The values live in settings/tracks/figure_eight.tres; docs/implementation.md documents each
## one (the editor drops comments from a .tres when it saves it). The
## defaults here are neutral on purpose: the editor leaves out of a .tres
## every value equal to its default, and the file must hold them all.

@export_group("Shape")
## Half the length of the eight (a in x = a·cos t), in m.
@export var half_length := 0.0
## Half the width of the eight (b in z = b·sin 2t), in m.
@export var half_width := 0.0
## Position of the start line on the curve (parameter t): 3π/2 − 0.4, on the
## straight that passes under the bridge, in rad.
@export var start_t := 0.0
## Points used to measure the curve, in points.
@export var fine_samples := 0
## Distance between centerline samples (adjusted to divide the lap), in m.
@export var sample_step := 0.0

@export_group("Bridge")
## Height of the road surface at the top of the bridge, in m.
@export var bridge_height := 0.0
## Spread of the bridge ramps (standard deviation of the bell curve); the
## steepest slope is bridge_height / (bridge_spread·√e), in m.
@export var bridge_spread := 0.0
## Distance along the lap beyond which a stretch of road counts as the other
## pass of the crossing, in m.
@export var other_pass_distance := 0.0

@export_group("Road")
## Width of the road between its edge lines, in m.
@export var road_width := 0.0
## Concrete shoulder outside each edge line, in m.
@export var shoulder_width := 0.0
## Thickness of the road deck, in m.
@export var deck_thickness := 0.0
## Height above the road at which a car is placed, in m.
@export var spawn_height := 0.0
## Color of the deck sides, underside and pillars.
@export var concrete_color := Color(0, 0, 0, 0)
## Roughness of the concrete and rail materials (0 glossy to 1 matte).
@export var material_roughness := 0.0

@export_group("Guard rails")
## Guard rails line the road where it is higher than this above the grass, in m.
@export var rail_min_height := 0.0
## Height of the guard rails, in m.
@export var rail_height := 0.0
## Thickness of the guard rails, in m.
@export var rail_thickness := 0.0
## Depth of the rail boxes into the deck, in m.
@export var rail_sink := 0.0
## Overlap of a rail box on the next one, so there is no seam to catch on, in m.
@export var rail_overlap := 0.0
## Friction of the guard rails: low, so a car touching one scrapes along.
@export var rail_friction := 0.0
## Color of the guard rails.
@export var rail_color := Color(0, 0, 0, 0)

@export_group("Pillars")
## Pillars hold the bridge where it is higher than this, in m.
@export var pillar_min_height := 0.0
## Distance between pillars, in m.
@export var pillar_spacing := 0.0
## Radius of a pillar, in m.
@export var pillar_radius := 0.0
## Distance kept between a pillar and the edge of the road passing beneath, in
## m.
@export var pillar_clearance := 0.0

@export_group("Ground")
## Grass beyond the eight on each side, in m.
@export var ground_margin := 0.0
## Depth of the grass below the road, in m.
@export var ground_depth := 0.0
## Base color of the grass.
@export var grass_color := Color(0, 0, 0, 0)
## Color of the 1 m grid lines on the grass.
@export var grass_line_color := Color(0, 0, 0, 0)
## Color of the 10 m grid lines on the grass.
@export var grass_major_color := Color(0, 0, 0, 0)

@export_group("Numerics")
## Distance around a recent position searched for the car's place along the
## lap, in m.
@export var search_window := 0.0
