extends RefCounted
## Godot Android 4.5 returns a safe rect local to the render window's decor.
## The root Window's final transform includes viewport scaling and letterbox
## translation, but (unlike a global screen transform) not the window origin.
static func logical_margins(view: Rect2, safe: Rect2, to_window: Transform2D) -> Vector4:
    if not view.has_area() or not safe.has_area() or not safe.is_finite() or (
            not to_window.is_finite() or absf(to_window.determinant()) < 0.0001):
        return Vector4.ZERO
    var drawable := to_window*view
    # In a fit viewport the letterbox might already contain the entire inset.
    if safe.grow(0.1).encloses(drawable):
        return Vector4.ZERO
    var clipped := drawable.intersection(safe)
    if not clipped.has_area():
        return Vector4.ZERO
    var bounds := (to_window.affine_inverse()*clipped).intersection(view)
    # Discard stale or malformed asynchronous Android window bounds.
    if bounds.size.x < view.size.x*0.55 or bounds.size.y < view.size.y*0.55:
        return Vector4.ZERO
    return Vector4(
        ceilf(maxf(0.0,bounds.position.x-view.position.x-0.01)),
        ceilf(maxf(0.0,bounds.position.y-view.position.y-0.01)),
        ceilf(maxf(0.0,view.end.x-bounds.end.x-0.01)),
        ceilf(maxf(0.0,view.end.y-bounds.end.y-0.01)))
