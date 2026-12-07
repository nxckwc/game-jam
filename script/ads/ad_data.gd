class_name AdData
extends Resource
## One ad's content. Create these from the AdManager inspector (Ad Pool -> Add Element),
## or save one as a .tres file to reuse it.

@export var title := "NEW AD"
@export var headline := "HEADLINE"
@export_multiline var blurb := ""
@export var cta := "CLICK"
@export_group("Colors")
@export var bg := Color(1.0, 0.92, 0.25)
@export var accent := Color(0.85, 0.05, 0.05)


## AdPopup still receives a Dictionary, so it doesn't need to change.
func to_dict() -> Dictionary:
	return {
		"title": title,
		"headline": headline,
		"blurb": blurb,
		"cta": cta,
		"bg": bg,
		"accent": accent,
	}
