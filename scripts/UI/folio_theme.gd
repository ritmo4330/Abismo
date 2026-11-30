extends RefCounted

const PAPER = preload("res://assets/UI/folio/dialogue_paper.png")
const TICKET = preload("res://assets/UI/folio/name_ticket.png")
const BUTTON = preload("res://assets/UI/folio/button_ticket.png")
const BOOKMARKS = preload("res://assets/UI/folio/bookmarks.png")
const INK := Color("3c332c")
const RED := Color("873e2b")
const CREAM := Color("f6ead5")
const MUTED := Color("7c7061")

static func paper(padding: float = 24.0) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = PAPER
	result.texture_margin_left = 80
	result.texture_margin_right = 160
	result.texture_margin_top = 20
	result.texture_margin_bottom = 24
	result.set_content_margin_all(padding)
	return result

static func ticket(padding: float = 12.0) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = TICKET
	result.texture_margin_left = 138
	result.texture_margin_right = 32
	result.texture_margin_top = 30
	result.texture_margin_bottom = 8
	result.set_content_margin_all(padding)
	return result

static func button(padding: float = 12.0) -> StyleBoxTexture:
	var result := ticket(padding)
	result.texture = BUTTON
	result.texture_margin_left = 24
	result.texture_margin_right = 32
	return result
