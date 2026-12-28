class_name Skills
## The skills Iset can take from each mage: after a win she picks ONE of the three.
## Each element has its own key: sand Q, wind E, lightning R. The first skill is the default
## (used when a chapter was skipped before picking).

const LIST := {
	"sand": [
		{"id": "wall", "name": "Элсэн хана", "desc": "Сум хаах элсэн хана босгоно.", "cooldown": 4.0},
		{"id": "shot", "name": "Элсэн сум", "desc": "Суманд оногдсон шидтэн түр манарна.", "cooldown": 3.0},
		{"id": "cloak", "name": "Элсэн нөмрөг", "desc": "Ойртсон сумыг устгана (1.5 сек).", "cooldown": 6.0},
	],
	"wind": [
		{"id": "push", "name": "Салхиар түлхэх", "desc": "Сумыг буцааж, галыг унтраана.", "cooldown": 2.0},
		{"id": "blade", "name": "Салхин ир", "desc": "Ирэнд өртсөн шидтэн түр манарна.", "cooldown": 2.5},
		{"id": "stride", "name": "Салхин алхам", "desc": "1 секунд гэмтэхгүй, хурд хоёр дахин өснө.", "cooldown": 5.0},
	],
	"lightning": [
		{"id": "blink", "name": "Гялбаа", "desc": "3 хүртэл нүд урагш шилжинэ.", "cooldown": 3.0},
		{"id": "bolt", "name": "Тэнгэрийн цохилт", "desc": "Аянга буулгаж шидтэнийг манаргана.", "cooldown": 5.0},
		{"id": "shield", "name": "Цахилгаан бамбай", "desc": "Дараагийн цохилтоос хамгаална.", "cooldown": 8.0},
	],
}
const KEYS := {"sand": "Q", "wind": "E", "lightning": "R"}

static func ids(element: String) -> Array:
	return LIST.get(element, []).map(func(s): return s.id)

static func info(element: String, id: String) -> Dictionary:
	for s in LIST.get(element, []):
		if s.id == id:
			return s
	return {}
