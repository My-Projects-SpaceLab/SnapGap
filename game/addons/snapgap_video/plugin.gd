@tool
extends EditorPlugin
## D179: puts snapgap_video.aar (tools/android_video) into the Android build. Nothing to do by hand: export as always.

var ex: AndroidPart


func _enter_tree() -> void:
	ex = AndroidPart.new()
	add_export_plugin(ex)


func _exit_tree() -> void:
	remove_export_plugin(ex)
	ex = null


class AndroidPart extends EditorExportPlugin:
	func _get_name() -> String:
		return "SnapGapVideo"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["snapgap_video/snapgap_video.aar"])
