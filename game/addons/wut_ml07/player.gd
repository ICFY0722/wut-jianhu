extends "res://scripts/explorer.gd"
## Preserve the baseline controller, capsule, speed and camera.
func in_park()->bool:
    return super.in_park() or (position.x< -647. and position.z<136. and position.z> -103.)
