class_name Cast
## Who is who: speaker name -> portrait and body sprite (0x72 DungeonTileset II).
## "" means narration (no portrait). "Исет?" is Nara without the helmet.

const D := "res://assets/dungeon/"

const PORTRAITS := {
	"": "",
	"Исет": D + "portrait_nara.png",
	"Исет?": D + "portrait_nara_free.png",
	"Нора": D + "portrait_seren.png",
	"Ибра": D + "portrait_ibra.png",
	"Кассиан": D + "portrait_cassian.png",
	"Озан хаан": D + "portrait_ozan.png",
	"Хөтлөгч": D + "portrait_announcer.png",
}

## Body sprites (8-frame strips: 0-3 idle, 4-7 run) for people who stand in story scenes.
const BODIES := {
	"Исет": D + "nara.png",
	"Исет?": D + "nara_free.png",
	"Нора": D + "seren.png",
	"Ибра": D + "ibra.png",
	"Кассиан": D + "cassian.png",
	"Озан хаан": D + "ozan.png",
}
