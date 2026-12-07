class_name Fmt
## How numbers read on screen, in one place: money and a fish's weight.


## Money: "$120".
static func coins(n: int) -> String:
	return "$%d" % n


## A weight to a tenth, as the prototype shows it: "2.0 lb".
static func lb(w: float) -> String:
	return String(TranslationServer.translate("%.1f lb")) % w
