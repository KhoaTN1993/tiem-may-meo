class_name Plugins
## Tìm lớp của plugin theo tên (class_name) lúc chạy, để dự án vẫn mở và chạy được khi chưa
## cài plugin. Mọi chỗ dùng AdMob và Google Play Billing đều đi qua đây, không gọi tên lớp trực tiếp.


## Trả script của lớp toàn cục có tên `name`, hoặc null nếu chưa cài plugin.
static func find(name: String) -> Script:
	for c in ProjectSettings.get_global_class_list():
		if str(c["class"]) == name:
			return load(str(c["path"]))
	return null


static func has_all(names: Array) -> bool:
	for n in names:
		if find(str(n)) == null:
			return false
	return true
