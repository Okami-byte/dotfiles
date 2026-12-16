-- Local overrides layered on top of helpers/icon_map.lua (generated upstream map).
-- Only add apps upstream doesn't map, or where you want a different glyph.
-- Refresh upstream with helpers/update_app_font.sh.
local ok, upstream = pcall(require, "helpers.icon_map")
local icons = ok and upstream or {}

local overrides = {
	-- Not mapped upstream
	["Clash Verge"] = ":kiro:",
	["Classycal"] = ":busycal:",
	["Equibop"] = ":discord:",
	["FlClash"] = ":kiro:",
	["Jellium Desktop"] = ":jellyfin:",
	["LX Music"] = ":music:",
	["Numi"] = ":calculator:",
	["Yandex Music"] = ":yandex_music:",
	["tauonmb"] = ":netease_music:",
	["小红书"] = ":apple_books:",
	["MailCraft"] = ":microsoft_outlook:",
}

for app, icon in pairs(overrides) do
	icons[app] = icon
end

return icons
