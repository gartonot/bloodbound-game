extends RefCounted

static func add(s: Dictionary, message: String) -> void:
	s.log.append(message)
	if s.log.size() > 60:
		s.log.pop_front()
