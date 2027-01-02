--!strict
-- La nuit : la montée au ciel du jeu (celle des voitures commandées au téléphone), et le bonus au réveil selon l'hôtel.
-- Motel : rien de plus qu'une nuit. Hôtel : les trois barres pleines et renforcées un moment. Hôtel de luxe : une journée entière.
-- GPL-3.0-or-later.
local Nuit = {}

local REPOS = 7 -- étape du jeu quand aucune montée n'est en cours ; 1 : elle monte, 2 à 4 : en haut, 5 : elle redescend
local MAX = 10.0 -- s : au-delà, on l'arrête
-- Secondes de jeu ; une journée du jeu dure 48 minutes.
local DUREES: { [string]: number } = { hotel = 10 * 60, luxe = 48 * 60 }
local RAPPEL = 15.0 -- s : le jeu peut retirer le bonus (chargement, tenue…), on le redemande
local BONUS = { "PLAYER::_SET_PLAYER_HEALTH_BOOST_ACTIVE", "PLAYER::_SET_PLAYER_STAMINA_BOOST_ACTIVE", "PLAYER::_SET_PLAYER_SPECIAL_ABILITY_BOOST_ACTIVE" }

local function appel(nom: string, sig: string, ...: any): (boolean, ...any)
    return pcall(vise.native.call, nom, sig, ...)
end

-- La montée au ciel --------------------------------------------------------------------------------------------------
type Vol = { t: number, parti: boolean, en_haut: boolean }
local vol: Vol? = nil
local function etape(): number?
    local ok, e = appel("STREAMING::_GET_INTER_CHARACTER_SWITCH_STATE", "->i32")
    return if ok and type(e) == "number" then e else nil
end
function Nuit.monter(ped: string): boolean
    if vol ~= nil or etape() ~= REPOS then
        return false
    end
    local okp, x, y, z = appel("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local okc, cap = appel("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if not okp or not okc or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or type(cap) ~= "number" then
        return false
    end
    local b = buffer.create(0x40) -- départ, arrivée (la même), deux noms sans effet ici, orientation, options
    for _, i in { 0, 0x10 } do
        buffer.writef32(b, i, x)
        buffer.writef32(b, i + 4, y)
        buffer.writef32(b, i + 8, z)
    end
    buffer.writef32(b, 0x30, cap)
    if not (appel("STREAMING::_START_PLAYER_MULTI_SWITCH", "buf->", b)) then
        return false
    end
    vol = { t = 0, parti = false, en_haut = false }
    return true
end
-- "monte", "haut" (une seule fois), "vol", "fini", ou "rate" si elle n'est pas partie.
function Nuit.suivre_vol(dt: number): string
    local q = vol
    if q == nil then
        return "fini"
    end
    q.t += dt
    local e = etape()
    if not q.parti then
        if e ~= nil and e ~= REPOS then
            q.parti = true
        elseif q.t > 0.7 then
            vol = nil
            return "rate"
        end
        return "monte"
    end
    if not q.en_haut and (e == nil or e >= 2 or q.t > MAX) then
        q.en_haut = true
        return "haut"
    end
    if e == REPOS or q.t > MAX then
        if e ~= REPOS then
            appel("STREAMING::STOP_PLAYER_SWITCH", "->")
        end
        vol = nil
        return "fini"
    end
    return if q.en_haut then "vol" else "monte"
end
function Nuit.arreter_vol()
    if vol ~= nil then
        vol = nil
        appel("STREAMING::STOP_PLAYER_SWITCH", "->")
    end
end

-- La fatigue ---------------------------------------------------------------------------------------------------------
-- Le jeu la garde à deux endroits (lu dans son code le 2/1/2027) : la fiche du personnage et son corps. C'est celle du corps qui
-- compte ; jusqu'à la 1.1.0 seule la fiche était remise à zéro. 0 = reposé, 100 = épuisé.
local FATIGUE = 10 -- SA_Fatigued
local VEILLE = 30.0 -- s après le réveil : le jeu peut compter après coup les heures sautées
local veille, pas_veille = 0.0, 0.0

local function fatigue(ped: string): number?
    local ok, v = appel("ATTRIBUTE::GET_ATTRIBUTE_RANK", "h,i32->i32", ped, FATIGUE)
    return if ok and type(v) == "number" then v else nil
end
local function effacer(ped: string, log: (string) -> ())
    local avant = fatigue(ped)
    local okp, i = appel("PLAYER::GET_PLAYER_INDEX", "->i32")
    local okc, perso = appel("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", if okp and type(i) == "number" then i else 0)
    local oke, place = appel("0x0CDE8ACB5D22736D", "u32->i32", if okc and type(perso) == "number" then perso else 0)
    local fiche: any, fiche_apres: any = nil, nil
    if oke and type(place) == "number" and place >= 0 then
        local _, v = appel("PLAYER::_GET_CHARACTER_STAT_VALUE", "i32,i32->i32", place, FATIGUE)
        appel("PLAYER::_SET_CHARACTER_STAT_VALUE", "i32,i32,i32->", place, FATIGUE, 0)
        local _, w = appel("PLAYER::_GET_CHARACTER_STAT_VALUE", "i32,i32->i32", place, FATIGUE)
        fiche, fiche_apres = v, w
    end
    appel("ATTRIBUTE::SET_ATTRIBUTE_BASE_RANK", "h,i32,i32->", ped, FATIGUE, 0)
    log(string.format("fatigue : corps %s -> %s, fiche %s -> %s", tostring(avant), tostring(fatigue(ped)), tostring(fiche), tostring(fiche_apres)))
end
function Nuit.reposer(ped: string, log: (string) -> ())
    effacer(ped, log)
    veille, pas_veille = VEILLE, 0
end
function Nuit.suivre_repos(dt: number, ped: string, log: (string) -> ())
    if veille <= 0 then
        return
    end
    veille -= dt
    pas_veille += dt
    if pas_veille < 1 then
        return
    end
    pas_veille = 0
    local f = fatigue(ped)
    if f ~= nil and f > 0 then
        log("fatigue revenue après le réveil")
        effacer(ped, log)
    end
end

-- Le bonus -----------------------------------------------------------------------------------------------------------
local reste: { [string]: number } = {} -- personnage -> secondes restantes
do
    local lu = vise.storage.get("bonus")
    if type(lu) == "table" then
        for k, v in lu :: { [any]: any } do
            if type(k) == "string" and type(v) == "number" and v > 0 and v <= DUREES.luxe then
                reste[k] = v
            end
        end
    end
end
local rappel, garde = RAPPEL, 0.0

local function personnage(): string?
    local okp, i = appel("PLAYER::GET_PLAYER_INDEX", "->i32")
    local ok, h = appel("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", if okp and type(i) == "number" then i else 0)
    return if ok and type(h) == "number" and h ~= 0 then string.format("%08X", h) else nil
end
local function regler(ped: string, oui: boolean, effet: boolean): boolean
    local tous = true
    for _, nom in BONUS do
        tous = appel(nom, "h,b,b->", ped, oui, effet) and tous
    end
    return tous
end
local function garder()
    vise.storage.set("bonus", reste)
end

function Nuit.reveil(ped: string, niveau: string, log: (string) -> ())
    local duree = DUREES[niveau]
    if duree == nil then
        return -- motel : une nuit, rien de plus
    end
    appel("PED::_RESTORE_PED_STAMINA", "h,f32->", ped, 1.0)
    local oka, a = appel("PLAYER::IS_SPECIAL_ABILITY_ENABLED", "h,i32->b", ped, 0)
    if oka and a == true then
        appel("PLAYER::_SET_PLAYER_SPECIAL_ABILITY_METER", "h,i32,f32->", ped, 0, 1.0)
    end
    local qui = personnage()
    if qui == nil then
        log("bonus : personnage illisible")
        return
    end
    reste[qui] = math.max(reste[qui] or 0, duree)
    rappel = 0
    garder()
    log(string.format("bonus %s : %s, %d min", niveau, if regler(ped, true, true) then "accepté" else "refusé par le jeu", reste[qui] // 60))
end

function Nuit.suivre_bonus(dt: number, ped: string, log: (string) -> ())
    if next(reste) == nil then
        return
    end
    rappel += dt
    if rappel < RAPPEL then
        return
    end
    local passe = rappel
    rappel = 0
    local qui = personnage()
    local r = if qui ~= nil then reste[qui] else nil
    if qui == nil or r == nil then
        return -- l'autre personnage n'a pas dormi à l'hôtel
    end
    r -= math.min(passe, RAPPEL * 2)
    if r <= 0 then
        reste[qui] = nil
        regler(ped, false, false)
        garder()
        log("bonus terminé")
        return
    end
    reste[qui] = r
    regler(ped, true, false)
    garde += passe
    if garde >= 60 then
        garde = 0
        garder()
    end
end

return Nuit
