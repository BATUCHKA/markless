class_name Skills
## The skills Iset can take from each mage: after a win she picks ONE of the three.
## Each element has its own key: sand Q, wind E, lightning R. The first skill is the default
## (used when a chapter was skipped before picking).

const LIST := {
	"sand": [
		{"id": "wall", "name": "Элсэн хана", "desc": "Урд чинь хана босож, сумыг хаана.", "cooldown": 4.0},
		{"id": "shot", "name": "Элсэн сум", "desc": "Шидтэнийг онох юм бол тэр гацна.", "cooldown": 3.0},
		{"id": "cloak", "name": "Элсэн нөмрөг", "desc": "Ойртсон сумыг элс устгана (1.5 сек).", "cooldown": 6.0},
	],
	"wind": [
		{"id": "push", "name": "Салхиар түлхэх", "desc": "Сумыг буцааж, галыг унтраана.", "cooldown": 2.0},
		{"id": "blade", "name": "Салхин ир", "desc": "Хурдан ир. Онох юм бол шидтэн гацна.", "cooldown": 2.5},
		{"id": "stride", "name": "Салхин алхам", "desc": "1 сек хоёр дахин хурдан, гэмтэхгүй.", "cooldown": 5.0},
	],
	"lightning": [
		{"id": "blink", "name": "Гялбаа", "desc": "3 нүд урагш гэнэт шилжинэ.", "cooldown": 3.0},
		{"id": "bolt", "name": "Тэнгэрийн цохилт", "desc": "Шидтэн дээр аянга буулгаж гацаана.", "cooldown": 5.0},
		{"id": "shield", "name": "Цахилгаан бамбай", "desc": "Дараагийн нэг цохилтыг хүлээж авна.", "cooldown": 8.0},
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
