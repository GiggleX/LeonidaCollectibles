-- The languages of the menu. One row each: code, its own name, more codes the game may use for it, and its letters:
-- nothing for Latin, "cyrillic", or "other" for those that VISE's own drawing layer lacks (Greek, Chinese, Japanese, Korean): they
-- only show while the mod's add-on draws, and the menu says how to get there.
-- The texts are in leonidacollectibles_lang_<code>.luau. A new language: that file and a row here, nothing else (BUILDING.md).
-- The game says its language as the hash of a code: seen so far en, de and ru. The code of the row, also as de-de, always counts;
-- the ones added here are what the game may use for a region.
-- Codes to give a new language, none of them seen in the game yet:
--     { "fr", "Français", { "fr-fr", "fr-ca" } }      { "it", "Italiano", { "it-it" } }            { "pl", "Polski", { "pl-pl" } }
--     { "tr", "Türkçe", { "tr-tr" } }                 { "uk", "Українська", { "uk-ua" }, "cyrillic" }
--     { "ja", "日本語", { "ja-jp", "jp" }, "other" }    { "ko", "한국어", { "ko-kr", "kr" }, "other" }
--     { "zh-hans", "简体中文", { "zh-cn", "zh", "cn" }, "other" }      { "zh-hant", "繁體中文", { "zh-tw", "tw" }, "other" }
return {
    { "es", "Español", { "es-mx", "es-419", "mx" } },
    { "ro", "Română" },
    { "de", "Deutsch" },
    { "pt", "Português (BR)", { "pt-br", "pt-pt", "br" } },
    { "ru", "Русский", nil, "cyrillic" },
}
