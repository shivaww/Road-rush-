extends Node

const APP_VERSION: int = 1
const MAX_PLAYERS: int = 5
const SERVER_HTTP_URL: String = "https://roadrush-server.onrender.com"
const SERVER_WS_URL: String = "wss://roadrush-server.onrender.com/ws"
const SUPABASE_URL: String = ""
const SUPABASE_ANON_KEY: String = ""

const CAR_COLORS: Array[Color] = [
	Color("#A8141B"), # 0 crimson red
	Color("#1446B5"), # 1 sapphire blue
	Color("#D4950A"), # 2 metallic gold-yellow
	Color("#136E42"), # 3 emerald racing green
	Color("#5828B8"), # 4 midnight purple
]

# Quality presets matching graphics_fps_brief.md
const GRAPHICS_PRESETS: Array[Dictionary] = [
	{
		"name": "Low",
		"res_scale": 0.65,
		"glow": false,
		"tree_3d_dist": 30.0,
		"draw_distance": 250.0,
		"particles": 0.30,
		"density": 0.55,
		"far_silhouettes": false,
		"shadows": false,
		"people": 0,
		"skids": false,
	},
	{
		"name": "Medium",
		"res_scale": 0.75,
		"glow": false,
		"tree_3d_dist": 60.0,
		"draw_distance": 400.0,
		"particles": 0.60,
		"density": 0.80,
		"far_silhouettes": true,
		"shadows": false,
		"people": 20,
		"skids": true,
	},
	{
		"name": "High",
		"res_scale": 1.0,
		"glow": true,
		"tree_3d_dist": 90.0,
		"draw_distance": 600.0,
		"particles": 1.0,
		"density": 1.0,
		"far_silhouettes": true,
		"shadows": false,
		"people": 50,
		"skids": true,
	},
]

# Runtime transition state between scenes
var next_mode_online: bool = false
var next_seed: int = 1
var next_slot: int = 0
var next_players: Array[Dictionary] = []
var active_room_client: Node = null


func get_preset(idx: int) -> Dictionary:
	return GRAPHICS_PRESETS[clampi(idx, 0, GRAPHICS_PRESETS.size() - 1)]
