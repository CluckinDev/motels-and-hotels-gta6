--!strict
-- Textes libres pour la liste native du jeu. Sous PengVIn, VISE::_SET_TEXT_LABEL est absent : PengVIn modifie avant
-- VISE la fonction de texte du jeu (CText::Get). Le pont vise.gameui sait, lui, créer un texte et en donner le
-- numéro, que list_menu_helpers accepte tel quel. Sans ce pont, le texte est rendu inchangé (ancienne méthode).
-- GPL-3.0-or-later.

local TextesMenu = {}
local connus: { [string]: number } = {}

function TextesMenu.ligne(texte: string): string | number
    local deja = connus[texte]
    if deja ~= nil then
        return deja
    end
    local pont = (vise :: any).gameui
    if type(pont) ~= "table" or type(pont.text_key) ~= "function" then
        return texte
    end
    local ok, cle, err = pcall(pont.text_key, texte)
    if ok and type(cle) == "number" and cle > 0 then
        connus[texte] = cle
        return cle
    end
    vise.log("textes_menu: « " .. texte .. " » refusé : " .. tostring(if ok then err else cle))
    return texte
end

-- À appeler au déchargement du script.
function TextesMenu.rendre()
    local pont = (vise :: any).gameui
    for _, cle in connus do
        if type(pont) == "table" and type(pont.text_key_release) == "function" then
            pcall(pont.text_key_release, cle)
        end
    end
    table.clear(connus)
end

return TextesMenu
