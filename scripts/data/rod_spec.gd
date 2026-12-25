class_name RodSpec
## Shared dimensions in metres. Change them here and everything follows.

const ROD_RADIUS := 1.0
const LANE_RADIUS := 1.6
const PLATFORM_RADIUS := 2.2
const PLATFORM_THICKNESS := 0.3
const LAYER_SPACING := 2.5
const BALL_RADIUS := 0.3
## Height above the first layer where the ball waits.
const DROP_HEIGHT := 2.0


static func layer_y(index: int) -> float:
	return -index * LAYER_SPACING


## Position on the ball's lane. Angle 0 faces the camera.
static func lane_position(angle: float, y: float) -> Vector3:
	return Vector3(sin(angle) * LANE_RADIUS, y, cos(angle) * LANE_RADIUS)
