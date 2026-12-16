extends RefCounted
## Only invoked by an explicit share gesture (or the isolated emulator fixture).
## The system chooser owns delivery. We never choose a recipient or report sent.
static func is_supported() -> bool:
    return OS.has_feature("android") and Engine.has_singleton("AndroidRuntime") and (
        Engine.has_singleton("JavaClassWrapper"))

static func open_chooser(message: String) -> bool:
    if message.is_empty() or message.length() > 320 or not is_supported():
        return false
    var runtime := Engine.get_singleton("AndroidRuntime")
    var wrapper := Engine.get_singleton("JavaClassWrapper")
    var activity: Variant = runtime.getActivity()
    if activity == null:
        return false
    var intent_class: Variant = wrapper.wrap("android.content.Intent")
    if intent_class == null:
        return false
    var intent: Variant = intent_class.Intent()
    if intent == null:
        return false
    intent.setAction("android.intent.action.SEND")
    intent.setType("text/plain")
    intent.putExtra("android.intent.extra.TEXT",message)
    # Godot 4.5 JNI marshals CharSequence as String, not Variant NIL.
    var chooser: Variant = intent_class.createChooser(intent,"Share race challenge")
    if chooser == null:
        return false
    activity.startActivity(chooser)
    return true
