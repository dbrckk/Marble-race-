extends RefCounted
## Publish only on an explicit Save Image gesture. Never opens a recipient
## chooser. Android MediaStore owns the user's Pictures/Marble Race album.
const ART := preload("res://scripts/duel_card.gd")
const CHALLENGE := preload("res://scripts/race_challenge.gd")

static func suggested_name(code: String) -> String:
    if CHALLENGE.parse(code).is_empty():
        return ""
    return "Marble-Race-Duel-%s-%d.png" % [code.right(5),Time.get_ticks_msec()]

static func save(image: Image, code: String, desktop_directory := "") -> Dictionary:
    var filename := suggested_name(code)
    if filename.is_empty() or image == null or image.get_size() != ART.EXPORT_SIZE:
        return {}
    if OS.has_feature("android"):
        var uri := _android_save(image,filename)
        return {} if uri.is_empty() else {
            "folder":"Pictures/Marble Race","filename":filename,"uri":uri}
    var folder := desktop_directory
    if folder.is_empty():
        var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
        if pictures.is_empty():
            var home := OS.get_environment("HOME")
            if not home.is_absolute_path() or home == "/":
                return {}
            pictures = home.path_join("Pictures")
        folder = pictures.path_join("Marble Race")
    if not folder.is_absolute_path() or DirAccess.make_dir_recursive_absolute(folder) != OK:
        return {}
    var path := folder.path_join(filename)
    if FileAccess.file_exists(path) or image.save_png(path) != OK:
        return {}
    return {"folder":folder,"filename":filename,"path":path}

static func _android_save(image: Image, filename: String) -> String:
    if OS.get_version().get_slice(".",0).to_int() < 10 or (
        not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper")):
        return ""
    var runtime := Engine.get_singleton("AndroidRuntime")
    var wrapper := Engine.get_singleton("JavaClassWrapper")
    var activity: Variant = runtime.getActivity()
    var media: Variant = wrapper.wrap("android.provider.MediaStore$Images$Media")
    var values_type: Variant = wrapper.wrap("android.content.ContentValues")
    var bitmap_type: Variant = wrapper.wrap("android.graphics.BitmapFactory")
    var format_type: Variant = wrapper.wrap("android.graphics.Bitmap$CompressFormat")
    if activity == null or media == null or values_type == null or bitmap_type == null or format_type == null:
        return ""
    var resolver: Variant = activity.getContentResolver()
    var collection: Variant = media.getContentUri("external_primary")
    var entry: Variant = values_type.ContentValues()
    if resolver == null or collection == null or entry == null:
        return ""
    var tmp := "user://."+filename
    if image.save_png(tmp) != OK:
        return ""
    var bitmap: Variant = bitmap_type.decodeFile(ProjectSettings.globalize_path(tmp))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
    if bitmap == null:
        return ""
    entry.put("_display_name",filename)
    entry.put("mime_type","image/png")
    entry.put("relative_path","Pictures/Marble Race")
    # String-backed numeric ContentValues avoid a boxed-Integer JNI overload.
    entry.put("is_pending","1")
    var uri: Variant = resolver.insert(collection,entry)
    if uri == null:
        bitmap.recycle()
        return ""
    var stream: Variant = resolver.openOutputStream(uri,"w")
    var format: Variant = format_type.valueOf("PNG")
    var saved := false
    if stream != null:
        if format != null:
            saved = bool(bitmap.compress(format,100,stream))
        stream.close()
    bitmap.recycle()
    if saved:
        entry.clear()
        entry.put("is_pending","0")
        # The URI already scopes this write to our one newly created row.
        # Non-null selection and arguments resolve the Android 10 overload.
        var published: Variant = resolver.update(uri,entry,"",PackedStringArray())
        if published is int and published == 1:
            return str(uri.toString())
    resolver.delete(uri,"",PackedStringArray())
    return ""
