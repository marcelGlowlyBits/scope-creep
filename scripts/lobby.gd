extends CenterContainer
## Host/Join menu. Only emits signals; main.gd does the networking.

signal host_requested
signal join_requested(address: String)

@onready var _ip_edit: LineEdit = %IpEdit
@onready var _status: Label = %Status


func _ready() -> void:
	%HostButton.pressed.connect(host_requested.emit)
	%JoinButton.pressed.connect(_on_join)
	_ip_edit.text_submitted.connect(func(_text: String) -> void: _on_join())
	set_status("Your LAN IP: %s" % ", ".join(lan_addresses()))


func set_status(text: String) -> void:
	_status.text = text


func set_busy(busy: bool) -> void:
	%HostButton.disabled = busy
	%JoinButton.disabled = busy
	_ip_edit.editable = not busy


func _on_join() -> void:
	var address := _ip_edit.text.strip_edges()
	join_requested.emit(address if not address.is_empty() else "127.0.0.1")


## IPv4 addresses in private LAN ranges, so the host can tell the other player what to type.
static func lan_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			result.append(address)
	if result.is_empty():
		result.append("unknown")
	return result
