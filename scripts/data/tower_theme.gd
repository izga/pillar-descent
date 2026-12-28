class_name TowerTheme
## Colours for a level. The theme changes every five levels.

const LEVELS_PER_THEME := 5
const THEMES: Array[Dictionary] = [
	{"name": "Strawberry Morning", "top": "ff9ebb", "bottom": "ffe6c7", "glow": "fff0b8", "icing": ["ff6fa3", "fff1f4"], "slope": "4fc9d9",
		"sponge": "f2b76b", "cream": "fff3dc", "rod": ["fffaf3", "ff9ab8"], "cloud": "fff4f6", "stars": 0.0},
	{"name": "Mint Lagoon", "top": "38b6c9", "bottom": "c9f7e0", "glow": "f5ffd0", "icing": ["3fd0a5", "fdf6e3"], "slope": "ff8f6b",
		"sponge": "8a5a44", "cream": "ffe9c9", "rod": ["ffffff", "9fe5d0"], "cloud": "f2fffb", "stars": 0.0},
	{"name": "Blueberry Night", "top": "1d1b54", "bottom": "7a4fb8", "glow": "b08cff", "icing": ["7d7bff", "ffc2e6"], "slope": "ffd057",
		"sponge": "d99a6c", "cream": "fff0ff", "rod": ["f3ecff", "a18bf0"], "cloud": "8f79d6", "stars": 1.0},
	{"name": "Caramel Sunset", "top": "f0605a", "bottom": "ffd27a", "glow": "fff3a6", "icing": ["8a4a2c", "ffce73"], "slope": "5bd0c6",
		"sponge": "f5d5a0", "cream": "fff8ea", "rod": ["fff6e6", "ffab6b"], "cloud": "ffe3bf", "stars": 0.0},
	{"name": "Neon Grape", "top": "2a0f52", "bottom": "e0408f", "glow": "ff7ad9", "icing": ["b14dff", "35e0e6"], "slope": "ffe14d",
		"sponge": "5b3a7a", "cream": "ffd9fb", "rod": ["ffe9fb", "ff77c8"], "cloud": "b45ad0", "stars": 0.8},
	{"name": "Lemon Sky", "top": "4aa8ff", "bottom": "fff6bf", "glow": "ffffff", "icing": ["ffd935", "ffffff"], "slope": "ff7fae",
		"sponge": "e8a85c", "cream": "fffbe6", "rod": ["ffffff", "ffe07a"], "cloud": "ffffff", "stars": 0.0},
]


static func for_level(id: int) -> Dictionary:
	@warning_ignore("integer_division")
	return THEMES[((maxi(id, 1) - 1) / LEVELS_PER_THEME) % THEMES.size()]


static func color(theme: Dictionary, key: String, index := -1) -> Color:
	return Color(theme[key] if index < 0 else theme[key][index % theme[key].size()])
