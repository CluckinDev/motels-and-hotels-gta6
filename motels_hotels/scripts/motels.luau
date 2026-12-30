--!strict
-- Motels & hôtels : se reposer dans les motels et hôtels du jeu, en payant une nuit à l'accueil.
--
-- * Les motels validés (réceptionniste du jeu à l'accueil) ont leur icône sur la carte et le radar,
--   avec son nom.
-- * Là où l'accueil est relevé, devant le comptoir, l'invite native du jeu « ONE ROOM ($prix) »
--   apparaît sur le réceptionniste du jeu (Linda au Starlet), à côté de ses actions habituelles. Elle ouvre un menu du jeu
--   (matin 8 h, après-midi 14 h, nuit 21 h). On choisit, on paie, la caméra monte au ciel (ou fondu
--   au noir si le jeu refuse), l'heure avance, on est soigné, et le jeu sauvegarde. Aucun message. Hôtel et luxe : bonus au réveil.
-- * Mode repérage (REPERAGE = true) : pour relever les comptoirs, le journal de VISE note la position
--   et l'orientation du joueur toutes les 2 s, l'argent lu par le jeu, et F8 marque un repère.
--
-- Script VISE (Luau). Positions des lieux : « GTA VI Landmarks Data »
-- (CC BY 4.0, gtadb.org et contributeurs, via ViceNet), et mod Safehouses (GPL-3.0-or-later) pour
-- Starlet, Manatee, Sunrise, Velvet Palm et un autre. Ce script est sous GPL-3.0-or-later.

local Liste = require("invite_liste")
local GameUI = require("game_ui")
local ViseHelpers = require("vise_helpers")
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local Textes = require("textes_menu") -- le même que celui des animations
local Nuit = require("motels_nuit")
local troupe = NpcDirector.Director.new({ default_cleanup_mode = "delete" })

-- ---------------------------------------------------------------------------------------------
-- Réglages
-- ---------------------------------------------------------------------------------------------
local REPERAGE = false           -- mode repérage des comptoirs (à couper une fois les comptoirs relevés)
local PRIX = { motel = 40, hotel = 95, luxe = 240 }
-- 23/12 : le menu du jeu qui s'ouvre sur « ONE ROOM » : jusqu'à quand dormir.
local REVEILS = {
    { texte = "Sleep until morning", heure = 8 },
    { texte = "Sleep until afternoon", heure = 14 },
    { texte = "Sleep until night", heure = 21 },
}
local FONDU = 1.2                -- secondes de fondu au noir, aller et retour
local NOIR_MIN = 2.5
local NOIR_MAX = 12.0
local PROCHE = 60.0              -- mètres : on surveille l'accueil quand le joueur est plus près
local ESSAI_STYLES = false     -- 21/12 : essai d'un style du jeu par lieu : seul STORE s'affiche
local STYLE_VANILLA = false    -- 21/12 : essai du style « hôtel » du jeu : rien ne s'affiche, abandonné
local PARENT_HOTEL = 0x065960E2  -- joaat("BLIP_STYLE_HOTEL"), présent dans la table du jeu
local PARENT_STORE = 0xFF09764C   -- joaat("BLIP_STYLE_STORE")
local PARENT_DEFAUT = 0xFA79D23F -- BLIP_STYLE_SAFEHOUSE, si aucun style de commerce n'est trouve
local SPRITE_MAISON = 0x9386A142 -- pictogramme de planque du jeu
-- Le lit, 64 × 64, un chiffre hexadécimal par point (opacité) ; dans le noir des pictogrammes du jeu (111111), qui ne teinte pas les nôtres.
local LIT = {
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000001100000000000000000000000000000000000000000000000000000000000008DD8000000000000000000000000000000000000000000000000000000",
    "000008FFFF80000000000000000000000000000000000000000000000000000000001EFFFFE10000000000000000000000000000000000000000000000000000",
    "00001EFFFFE1000000000000000000000000000000000000000000000000000000001EFFFFE10000000000000000000000000000000000000000000000000000",
    "00001EFFFFE1000000000000000000000000000000000000000000000000000000001EFFFFE10000000000000000000000000000000000000000000000000000",
    "00001EFFFFE1000000000000000000000000000000000000000000000000000000001EFFFFE10000000000000000001111111111111111111100000000000000",
    "00001EFFFFE1000001477510000001DEEEEEEEEEEEEEEEEEEEDA61000000000000001EFFFFE100006DFFFFD6000001EFFFFFFFFFFFFFFFFFFFFFFD5000000000",
    "00001EFFFFE10007FFFFFFFF700001EFFFFFFFFFFFFFFFFFFFFFFFF90000000000001EFFFFE1003FFFFFFFFFF30001EFFFFFFFFFFFFFFFFFFFFFFFFF90000000",
    "00001EFFFFE100AFFFFFFFFFFA0001EFFFFFFFFFFFFFFFFFFFFFFFFFF500000000001EFFFFE100DFFFFFFFFFFD0001EFFFFFFFFFFFFFFFFFFFFFFFFFFD100000",
    "00001EFFFFE101EFFFFFFFFFFE1001EFFFFFFFFFFFFFFFFFFFFFFFFFFF50000000001EFFFFE100DFFFFFFFFFFD0001EFFFFFFFFFFFFFFFFFFFFFFFFFFFA00000",
    "00001EFFFFE100AFFFFFFFFFFA0001EFFFFFFFFFFFFFFFFFFFFFFFFFFFD0000000001EFFFFE1003FFFFFFFFFF30001EFFFFFFFFFFFFFFFFFFFFFFFFFFFE10000",
    "00001EFFFFE10007FFFFFFFF700001EFFFFFFFFFFFFFFFFFFFFFFFFFFFE1000000001EFFFFE100005DFFFFD6000001EFFFFFFFFFFFFFFFFFFFFFFFFFFFE10000",
    "00001EFFFFE1000001477510000001FFFFFFFFFFFFFFFFFFFFFFFFFFFFE1000000001EFFFFE100000000000000000189999999999999999999999FFFFFE10000",
    "00001EFFFFE100000000000000000000000000000000000000000EFFFFE1000000001EFFFFE100000000000000000000000000000000000000001EFFFFE10000",
    "00001EFFFFE211111111111111111111111111111111111111112EFFFFE1000000001EFFFFFEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEFFFFFE10000",
    "00001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE1000000001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE10000",
    "00001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE1000000001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE10000",
    "00001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE1000000001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE10000",
    "00001EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFE1000000001EFFFFFEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEFFFFFE10000",
    "00001EFFFFE211111111111111111111111111111111111111112EFFFFE1000000001EFFFFE100000000000000000000000000000000000000001EFFFFE10000",
    "00001EFFFFE100000000000000000000000000000000000000001EFFFFE1000000001EFFFFE100000000000000000000000000000000000000001EFFFFE10000",
    "00001EFFFFE100000000000000000000000000000000000000001EFFFFE1000000001EFFFFE100000000000000000000000000000000000000001EFFFFE10000",
    "00001EFFFFE100000000000000000000000000000000000000001EFFFFE10000000008FFFF80000000000000000000000000000000000000000008FFFF800000",
    "0000008DD8000000000000000000000000000000000000000000008DD80000000000000110000000000000000000000000000000000000000000000110000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
    "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
}
local lit_sprite: number? = nil
local lit_refus = 0
local function pictogramme_lit(): (number?, string?)
    if lit_sprite ~= nil then
        return lit_sprite, nil
    end
    local octets = {}
    for c in string.gmatch(table.concat(LIT), "%x") do
        table.insert(octets, "\17\17\17" .. string.char((tonumber(c, 16) :: number) * 17))
    end
    local s, err = GameUI.map.sprite("motels_hotels", { rgba = table.concat(octets), width = 64, height = 64 })
    lit_sprite = s
    return s, err
end

type Accueil = { x: number, y: number, z: number, cx: number, cy: number, cz: number, modele: string? }
type Lieu = { nom: string, x: number, y: number, z: number, niveau: string, accueil: Accueil? }

-- Place du réceptionniste du jeu, relevée pendant le repérage (F8 face à lui).
local ACCUEILS: { [string]: Accueil } = {
    -- x, y, z : la place du réceptionniste ; cx, cy, cz : le client face à lui (position du F8).
    ["Starlet Motel"] = { x = -5347.31, y = 3511.69, z = 66.77, cx = -5344.54, cy = 3512.49, cz = 66.84 }, -- Linda
    ["Plaza Island Motel"] = { x = -5150.67, y = -3118.31, z = 3.76, cx = -5151.76, cy = -3120.75, cz = 3.84 },
    ["Rico Huxley Hotels"] = { x = -561.67, y = -569.39, z = 3.10, cx = -563.27, cy = -571.57, cz = 3.13 },
    ["Tequesta Tides Hotel & Spa"] = { x = -508.04, y = -794.63, z = 4.21, cx = -508.45, cy = -791.68, cz = 4.21 },
    -- Relevé le 20/12 (réceptionniste) ; The Sumerian Hotel.
    ["The Sumerian Hotel"] = { x = -349.76, y = 851.56, z = 3.67, cx = -352.43, cy = 852.48, cz = 3.69 },
    -- Relevé le 21/12 (réceptionniste) ; Ozius Hotel.
    ["Ozius Hotel"] = { x = -490.21, y = 1516.13, z = 3.03, cx = -491.76, cy = 1513.11, cz = 3.08 },
}

local LIEUX: { Lieu } = {
    { nom = "Starlet Motel", x = -5338.86, y = 3504.67, z = 67.00, niveau = "motel" },       -- Port Gellhorn
    { nom = "Plaza Island Motel", x = -5151.67, y = -3125.22, z = 3.90, niveau = "motel" },  -- Watson Bay
    { nom = "Rico Huxley Hotels", x = -561.67, y = -569.39, z = 3.10, niveau = "luxe" },     -- Downtown, Vice City
    { nom = "Tequesta Tides Hotel & Spa", x = -508.04, y = -794.63, z = 4.21, niveau = "hotel" }, -- Tequesta
    { nom = "The Sumerian Hotel", x = -349.76, y = 851.56, z = 3.67, niveau = "hotel" }, -- trouvé le 20/12, nord de Vice City
    { nom = "Ozius Hotel", x = -491.76, y = 1513.11, z = 3.08, niveau = "hotel" }, -- trouvé le 21/12
}

-- 28/12 : zones sans hôtel (demandé). Lieux d'hébergement du jeu, hors repaires de gangs, à plus de 750 m d'un
-- autre. Position approximative : la première fois que vous approchez, on cherche avec le jeu une place dehors pour le gérant,
-- et elle est gardée avec les hôtels ajoutés.
local A_POSER: { { nom: string, x: number, y: number, essais: number } } = {
    { nom = "X Hotel", x = -1753.8, y = -506.5, essais = 0 },
    { nom = "Congress Inn", x = -2108.2, y = 4.0, essais = 0 },
    { nom = "Easy Inn Motel", x = -6113.6, y = 4345.8, essais = 0 },
    { nom = "Williams Guest House", x = -5603.9, y = 6865.1, essais = 0 },
    { nom = "Trailhead Cabin", x = -2826.4, y = 6102.8, essais = 0 },
    { nom = "Lagoon", x = 1886.4, y = 1052.1, essais = 0 }, -- déjà posé ; ici pour la page « Tests: Hotels »
}

-- Repérage (F6, dans l'ordre) : candidats à vérifier sur place (réceptionniste ? intérieur ?).
-- Positions approximatives de la carte communautaire ; z = nil : altitude inconnue, cherchée sur place.
type Visite = { nom: string, x: number, y: number, z: number?, niveau: string? }
-- 21/12 : hôtels et motels de la carte communautaire pas encore validés (83). F6 = suivant.
local A_VISITER: { Visite } = {
}

local AUCUN = string.rep("\0", 16)
local MODELE_RECEPTIONNISTE = "0x268D3D24EDE9306E" -- réceptionniste du High Life Hotel

local function log(m: string)
    vise.log("motels: " .. m)
end

if not vise.native.available() then
    log("pas de jeu ici (hôte hors ligne) : rien à faire")
    return
end

-- Réceptionnistes que nous plaçons nous-mêmes (F7), là où le jeu n'en met pas.
type NotreReceptionniste = { sol: boolean?, nom: string, x: number, y: number, z: number, cap: number, ped: string?, attente: boolean, modele: string?, niveau: string?, essai: number?, change: number?, refus: number?, verif: number? }
local NOS_RECEPTIONNISTES: { NotreReceptionniste } = {}

-- Hôtels ajoutés en jeu (F8 face au réceptionniste, 21/12), gardés dans scripts/.data/motels.json.
local ajoutes_sauves = vise.storage.get("ajoutes")
-- 30/12 : le Lagoon, relevé devant son gérant (un personnage du jeu) volontairement.
do
    local l: any = if type(ajoutes_sauves) == "table" then ajoutes_sauves else {}
    local choix: any = vise.storage.get("choix")
    local connu = type(choix) == "table" and choix["Lagoon"] == "retire"
    for _, h in l do
        connu = connu or (type(h) == "table" and h.nom == "Lagoon")
    end
    if not connu then
        table.insert(l, { nom = "Lagoon", x = 1886.60, y = 1050.70, z = 4.84, cx = 1886.44, cy = 1052.09, cz = 4.86, niveau = "hotel", modele = "0xAAC258CB8A287ADF" })
        vise.storage.set("ajoutes", l)
        ajoutes_sauves = l
    end
end
if type(ajoutes_sauves) == "table" then
    for _, h in ajoutes_sauves do
        if type(h) == "table" and type(h.nom) == "string" and type(h.x) == "number" then
            ACCUEILS[h.nom] = { x = h.x, y = h.y, z = h.z, cx = h.cx, cy = h.cy, cz = h.cz, modele = h.modele }
            if h.pnj == true then
                table.insert(NOS_RECEPTIONNISTES, { nom = h.nom, x = h.x, y = h.y, z = h.z, cap = h.cap or 0, ped = nil, attente = false, modele = h.modele, niveau = h.niveau, sol = h.sol == true })
            end
            table.insert(LIEUX, { nom = h.nom, x = h.cx, y = h.cy, z = h.cz, niveau = h.niveau or "hotel" })
        end
    end
end

-- Ce qui a été décidé pour chacun, depuis le menu de VISE : "garde" ou "retire".
local NOUVEAUX = table.clone(A_POSER)
local choix_faits: any = vise.storage.get("choix")
if type(choix_faits) ~= "table" then
    choix_faits = {}
end
for i = #A_POSER, 1, -1 do
    local s = A_POSER[i]
    if ACCUEILS[s.nom] ~= nil or choix_faits[s.nom] == "retire" then
        table.remove(A_POSER, i) -- déjà posé
    else
        table.insert(LIEUX, { nom = s.nom, x = s.x, y = s.y, z = 5, niveau = "motel" }) -- l'icône, en attendant
    end
end

-- 21/12 : tri des lieux à visiter. La carte du jeu connaît tous ses intérieurs (même loin) : un lieu
-- sans aucun intérieur autour de ses coordonnées (à ±20 m, plusieurs hauteurs) est retiré de la liste.
do
    local avant = table.clone(A_VISITER)
    local retires: { string } = {}
    for i = #A_VISITER, 1, -1 do
        local v = A_VISITER[i]
        local trouve = false
        for _, dx in { 0, 20, -20 } do
            for _, dy in { 0, 20, -20 } do
                for _, z in { v.z or 4, 8, 14, 25 } do
                    local ok, id = pcall(vise.native.call, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", v.x + dx, v.y + dy, z)
                    if ok and type(id) == "number" and id ~= 0 then
                        trouve = true
                        break
                    end
                end
                if trouve then break end
            end
            if trouve then break end
        end
        if not trouve then
            table.insert(retires, v.nom)
            table.remove(A_VISITER, i)
        end
    end
    if #A_VISITER == 0 and #avant > 0 then
        -- Aucun intérieur trouvé nulle part : le jeu ne répond sans doute pas de loin. On garde tout.
        A_VISITER = avant
        retires = {}
        vise.log("motels: tri des intérieurs impossible d'ici (aucun trouvé) : liste gardée entière")
    end
    vise.log(string.format("motels: tri des intérieurs : %d lieux gardés, %d sans intérieur retirés (%s)",
        #A_VISITER, #retires, table.concat(retires, ", ")))
end

for _, l in LIEUX do
    l.accueil = ACCUEILS[l.nom]
    for i = #A_VISITER, 1, -1 do
        if A_VISITER[i].nom == l.nom then
            table.remove(A_VISITER, i)
        end
    end
end

local function appel(nom: string, sig: string, ...: any): (boolean, ...any)
    return pcall(vise.native.call, nom, sig, ...)
end

local function joueur(): string?
    local ok, ped = appel("PLAYER::PLAYER_PED_ID", "->h")
    if ok and type(ped) == "string" and ped ~= AUCUN then
        return ped
    end
    return nil
end

local function position(ent: string): (number?, number?, number?)
    local ok, x, y, z = appel("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ent, true)
    if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
        return x, y, z
    end
    return nil, nil, nil
end

local function cap(ent: string): number
    local ok, h = appel("ENTITY::GET_ENTITY_HEADING", "h->f32", ent)
    return if ok and type(h) == "number" then h else 0
end

local function en_mission(): boolean
    local ok, v = pcall((vise :: any).gameui.mission_flag)
    return ok and v == true
end
local function a_pied(ped: string): boolean
    local ok, dedans = appel("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false)
    return ok and dedans == false
end

-- L'argent liquide du joueur (portefeuille). 1.0.2.1 n'a plus de natives MONEY:: : VISE::_ADD_CASH
-- avec 0 lit le solde, avec un nombre négatif le débite ; -1 = inventaire indisponible.
local PORTEFEUILLE = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY
local function argent(_ped: string): number?
    local ok, n = appel("VISE::_ADD_CASH", "u32,i64->i64", PORTEFEUILLE, 0)
    return if ok and type(n) == "number" and n >= 0 then n else nil
end

local function distance2d(ax: number, ay: number, bx: number, by: number): number
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

-- ---------------------------------------------------------------------------------------------
-- Icônes sur la carte
-- ---------------------------------------------------------------------------------------------
-- Cherche dans le jeu un style d'icône de commerce (superette, station-service…). En le prenant
-- comme parent, nos icônes héritent de son comportement : visibles seulement à partir d'un certain
-- zoom, et rangées avec les commerces dans les filtres. Les styles du jeu s'appellent
-- BLIP_STYLE_<NOM> (vérifié : joaat("BLIP_STYLE_SAFEHOUSE") = 0xFA79D23F).
local CANDIDATS = {
    "SHOP", "SHOPS", "STORE", "STORES", "SHOP_STORE", "SHOP_GENERAL", "GENERAL_STORE", "CONVENIENCE",
    "CONVENIENCE_STORE", "SHOP_CONVENIENCE", "STORE_CONVENIENCE", "SUPERMARKET", "MINIMART", "MINI_MART",
    "GAS", "GAS_STATION", "SHOP_GAS", "FUEL", "PETROL", "PETROL_STATION", "SERVICE", "SERVICES",
    "SERVICE_STATION", "BUSINESS", "BUSINESSES", "AMENITY", "AMENITIES", "POI", "POINT_OF_INTEREST",
    "SHORT_RANGE", "SHORTRANGE", "SHOP_SHORT_RANGE", "LOCATION", "LOCATIONS", "PLACE", "ACTIVITY",
    "ACTIVITIES", "HOTEL", "MOTEL", "LODGING", "PROPERTY", "PROPERTIES", "BANK", "ATM", "RESTAURANT",
    "FOOD", "BAR", "CLUB", "CLOTHING", "CLOTHES", "CLOTHING_STORE", "GUN_STORE", "GUNSTORE", "AMMUNATION",
    "WEAPON_STORE", "BARBER", "TATTOO", "MECHANIC", "CAR_WASH", "PHARMACY", "HOSPITAL", "MEDICAL",
    "POLICE", "VENDOR", "MERCHANT", "SHOPKEEPER", "TRADE", "SALE", "AMBIENT", "AMBIENT_SHOP",
    "MINIMAP_SHOP", "MAP_SHOP", "STATIC", "STATIC_SHOP", "WORLD", "WORLD_POI", "DISCOVERABLE",
}
local function sonder_styles(): number?
    local trouves = {}
    local premier: number? = nil
    for _, nom in CANDIDATS do
        local h = vise.joaat("BLIP_STYLE_" .. nom)
        local id = GameUI.map.style("motels_sonde", { parent = h })
        if id ~= nil then
            table.insert(trouves, string.format("%s=0x%08X", nom, h))
            pcall(GameUI.map.remove_style, "motels_sonde")
            -- Ni HOTEL ni STORE_CONVENIENCE comme parent n'affichent nos icônes : on garde la planque.
            local _ = h
        end
    end
    log("styles du jeu trouvés : " .. (if #trouves > 0 then table.concat(trouves, ", ") else "aucun"))
    return premier
end

local icones_posees: { [string]: boolean } = {}
local style_icones: number? = nil
local filtre_refus = 0

-- Pose les icônes qui manquent. Le jeu refuse tant qu'il charge : on réessaie plus tard.
local function poser_icones(): boolean
    if ESSAI_STYLES then
        -- 21/12 : un style du jeu différent par lieu, pour voir lesquels s'affichent.
        local styles = {
            { "STORE", 0xFF09764C }, { "LOCATION", 0xE4229E31 }, { "ACTIVITY", 0xC277C3A0 },
            { "PROPERTY", 0xC601B611 }, { "STORE_CONVENIENCE", 0xE796A576 }, { "HOTEL", 0x065960E2 },
        }
        local poses = 0
        for i, l in LIEUX do
            local st = styles[((i - 1) % #styles) + 1]
            local cat = "motels_essai_" .. st[1]
            local style, err = GameUI.map.style(cat, { parent = st[2] })
            if style ~= nil and GameUI.map.category(cat, { style = style, text = st[1] }) then
                pcall(GameUI.map.clear, cat)
                if GameUI.map.poi(l.nom, { x = l.x, y = l.y, z = l.z }, cat, { text = l.nom, persist = false }) ~= nil then
                    poses += 1
                    log(string.format("essai : %s -> style du jeu %s", l.nom, st[1]))
                end
            else
                log("essai : style " .. st[1] .. " refusé : " .. tostring(err))
            end
        end
        return poses > 0
    end
    if style_icones == nil and STYLE_VANILLA then
        -- 21/12 : l'icône « hôtel » du jeu telle quelle (pictogramme, couleurs, filtres et apparition
        -- selon le zoom et la distance hérités du style du jeu).
        local style, err = GameUI.map.style("motels_hotels", { parent = PARENT_HOTEL })
        if style == nil then
            log("style hôtel du jeu refusé : " .. tostring(err))
            return false
        end
        local ok, cerr = GameUI.map.category("motels_hotels", { style = style, text = "Hotel" })
        if not ok then
            log("catégorie pas encore acceptée : " .. tostring(cerr))
            return false
        end
        style_icones = style
        pcall(GameUI.map.clear, "motels_hotels")
        log("icônes : style hôtel du jeu (0x065960E2)")
    end
    if style_icones == nil then
        -- 21/12 : parent BLIP_STYLE_STORE, le seul style de commerce du jeu qui affiche nos icônes, avec
        -- son apparition selon le zoom ; pictogramme et couleurs remplacés (seul, il donne un rond noir).
        local parent = PARENT_STORE
        -- Pictogramme : un lit dessiné par nous (28/12). Celui de l'hôtel du jeu (0xC9A8F541) ne se voit que dans la
        -- liste de gauche, pas sur la carte. Refusé dix fois : la maison des planques.
        local sprite, serr = pictogramme_lit()
        if sprite == nil then
            lit_refus += 1
            if lit_refus < 10 then
                log("lit pas encore accepté : " .. tostring(serr))
                return false
            end
            sprite = SPRITE_MAISON
        end
        -- Rangés avec les « Activities » du jeu (28/12) : sa catégorie « activity ». Refusée dix fois : sans catégorie.
        local rang: number? = if filtre_refus < 10 then 0x3E163046 else nil
        local style, err = GameUI.map.style("motels_hotels", {
            category = rang, parent = parent, sprite = sprite, -- couleurs : celles du parent (28/12), nommées, les seules que la liste de la carte lise
        })
        if style == nil then
            log("style avec pictogramme de planque refusé (" .. tostring(err) .. "), essai avec celui du parent")
            style, err = GameUI.map.style("motels_hotels", {
                category = rang, parent = parent, -- couleurs : celles du parent (28/12), nommées, les seules que la liste de la carte lise
            })
        end
        if style == nil and rang ~= nil then
            filtre_refus += 1
        end
        if style == nil then
            log("style d'icône pas encore accepté : " .. tostring(err))
            return false
        end
        local ok, cerr = GameUI.map.category("motels_hotels", { style = style, text = "Hotel" })
        if not ok then
            log("catégorie pas encore acceptée : " .. tostring(cerr))
            return false
        end
        style_icones = style
        -- Repartir de zéro : retire les icônes gardées par une version précédente du script.
        pcall(GameUI.map.clear, "motels_hotels")
    end
    local n, manquants = 0, 0
    for _, l in LIEUX do
        if icones_posees[l.nom] then
            n += 1
        else
            local id, perr = GameUI.map.poi(l.nom, { x = l.x, y = l.y, z = l.z }, "motels_hotels", { text = l.nom, persist = false })
            if id ~= nil then
                icones_posees[l.nom] = true
                n += 1
            else
                manquants += 1
                if manquants == 1 then
                    log("icône pas encore acceptée (" .. l.nom .. ") : " .. tostring(perr))
                end
            end
        end
    end
    -- Pendant le repérage : les lieux encore à vérifier, au turquoise des planques, pour s'y retrouver.
    local a_verifier = 0
    if REPERAGE and manquants == 0 then
        local okc = pcall(function()
            local st = GameUI.map.style("motels_a_verifier", { parent = PARENT_DEFAUT, sprite = SPRITE_MAISON })
            if st ~= nil then
                GameUI.map.category("motels_a_verifier", { style = st, text = "A verifier" })
                pcall(GameUI.map.clear, "motels_a_verifier")
                for _, v in A_VISITER do
                    if GameUI.map.poi("? " .. v.nom, { x = v.x, y = v.y, z = v.z or 0 }, "motels_a_verifier",
                        { text = "? " .. v.nom, persist = false }) ~= nil then
                        a_verifier += 1
                    end
                end
            end
        end)
        if not okc then
            log("icônes « à vérifier » refusées")
        end
    end
    if manquants == 0 then
        log(string.format("%d icônes posées sur la carte (+ %d à vérifier)", n, a_verifier))
        return true
    end
    return false
end

-- ---------------------------------------------------------------------------------------------
-- Réceptionnistes : ceux du jeu (Linda au Starlet…). On ne crée personne : on cherche le personnage
-- qui se tient à la place de l'accueil et on accroche l'invite sur lui. S'il n'est pas là (la nuit,
-- une mission…), pas de chambre.
-- ---------------------------------------------------------------------------------------------
type Poste = { lieu: Lieu, ped: string?, invite: number? }
local postes: { [string]: Poste } = {}
local icones_a_refaire = false
local CHERCHE_RAYON = 2.0 -- mètres autour de la place relevée

-- Options de PED::GET_CLOSEST_PED qui trouvent l'employé derrière son comptoir (relevées au
-- Starlet : combinaison 26 = non, oui, [sortie], non, oui, oui, non).
-- Deux réglages de recherche : celui des premiers accueils, et celui qui trouve les réceptionnistes que
-- le premier écarte (relevé le 21/12 au High Life Hotel : options 17).
local RECHERCHES = {
    { false, true, false, true, true, false },
    { true, false, false, false, true, false },
}
local function modele_de(p: string): string?
    local ok, m = appel("ENTITY::GET_ENTITY_MODEL", "h->u64", p)
    if ok and type(m) == "string" and #m > 2 then
        return (string.gsub(string.upper(m), "^0X", "0x"))
    end
    return nil
end

local function chercher(a: Accueil, joueur_ped: string, o: { boolean }): string?
    -- 21/12 : lieu avec un responsable désigné (F8 sur lui) : seulement lui, même s'il fait sa ronde.
    local rayon = if a.modele ~= nil then 40.0 else CHERCHE_RAYON
    local sortie = buffer.create(16)
    local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
        a.x, a.y, a.z, rayon, o[1], o[2], sortie, o[3], o[4], o[5], o[6])
    if ok and trouve == true then
        local autre = buffer.readstring(sortie, 0, 16)
        if autre ~= AUCUN and autre ~= joueur_ped then
            if a.modele ~= nil and modele_de(autre) ~= a.modele then
                return nil
            end
            return autre
        end
    end
    return nil
end

local function receptionniste_a(a: Accueil, joueur_ped: string): string?
    local r = nil
    for _, o in RECHERCHES do
        r = chercher(a, joueur_ped, o)
        if r ~= nil then
            return r
        end
    end
    -- Aucun des réglages connus : on les essaie tous, et on retient celui qui marche (21/12, Sapphire).
    for combo = 0, 63 do
        local o = {}
        for k, bit in { 1, 2, 4, 8, 16, 32 } do
            o[k] = bit32.band(combo, bit) ~= 0
        end
        r = chercher(a, joueur_ped, o)
        if r ~= nil then
            table.insert(RECHERCHES, o)
            log(string.format("réglage de recherche %d retenu", combo))
            return r
        end
    end
    return nil
end

local function receptionniste_a_ancien(a: Accueil, joueur_ped: string): string?
    for _, o in RECHERCHES do
        local sortie = buffer.create(16)
        local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            a.x, a.y, a.z, CHERCHE_RAYON, o[1], o[2], sortie, o[3], o[4], o[5], o[6])
        if ok and trouve == true then
            local autre = buffer.readstring(sortie, 0, 16)
            if autre ~= AUCUN and autre ~= joueur_ped then
                return autre
            end
        end
    end
    return nil
end

local function valide(ent: string?): boolean
    if ent == nil then
        return false
    end
    local ok, v = pcall(vise.native.handle_valid, ent)
    return ok and v == true
end

local function liberer(poste: Poste)
    if poste.invite ~= nil then
        Liste.retirer(poste.invite)
        poste.invite = nil
    end
    poste.ped = nil
end

local PORTEE_INVITE = 3.0 -- m autour de la place du client
local function retirer_invite(poste: Poste)
    if poste.invite ~= nil then
        Liste.retirer(poste.invite)
        poste.invite = nil
    end
end

local function cible_du_joueur(): string?
    local sortie = buffer.create(16)
    local ok, trouve = appel("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,b,b->b", 0, sortie, false, false)
    if ok and trouve == true then
        local e = buffer.readstring(sortie, 0, 16)
        if e ~= AUCUN then
            return e
        end
    end
    return nil
end

-- Invite « ONE ROOM » sur le réceptionniste quand le joueur est devant le comptoir.
local function maj_invite(poste: Poste, px: number, py: number)
    local a = poste.lieu.accueil :: Accueil
    local ped = poste.ped
    -- 21/12 : le gérant qui se déplace (ranch…) garde l'invite : on la propose aussi à côté de lui.
    local proche_de_lui = false
    if ped ~= nil and valide(ped) then
        local gx, gy = position(ped)
        proche_de_lui = gx ~= nil and gy ~= nil and distance2d(px, py, gx, gy) <= 2.5
    end
    -- Une ligne dans la liste du jeu (Rond) quand le réceptionniste est visé (L2).
    if ped == nil or not Liste.vise() or cible_du_joueur() ~= ped or not valide(ped) or (distance2d(px, py, a.cx, a.cy) > PORTEE_INVITE and not proche_de_lui) then
        retirer_invite(poste)
        return
    end
    if poste.invite ~= nil and Liste.existe(poste.invite) then
        return
    end
    retirer_invite(poste)
    local texte = string.format("ONE ROOM ($%d)", PRIX[poste.lieu.niveau] or PRIX.motel)
    local id, err = Liste.creer(texte, Liste.ROND)
    if id ~= nil then
        poste.invite = id
        log(string.format("invite ONE ROOM posée à %s", poste.lieu.nom))
    else
        log("invite impossible à " .. poste.lieu.nom .. " : " .. tostring(err))
    end
end

local function brancher(poste: Poste, ped: string)
    liberer(poste)
    poste.ped = ped
    log("réceptionniste présent à " .. poste.lieu.nom)
end

-- ---------------------------------------------------------------------------------------------
-- Le focus du jeu (L2) : quand le joueur cible le réceptionniste, l'action « Talk » du jeu devient
-- « ONE ROOM ($prix) » (on remplace son texte, INTERACT_GREET, le temps du ciblage). Le choix se
-- voit à la réaction du personnage : GET_IS_PED_RESPONDING_TO_POSITIVE_INTERACTION passe à vrai
-- après un « Talk » (relevé par VISE en jeu, docs/re-deep/ambient-speech-1.0.2.1.md).
-- ---------------------------------------------------------------------------------------------
-- Les textes des actions « positives » du focus (Talk, Defuse…). Leurs noms ne sont pas documentés :
-- on essaie des noms probables au démarrage et on garde ceux que le jeu connaît (journal : « libellés »).
local NOMS_POSITIFS = {
    "INTERACT_GREET", "INTERACT_TALK", "INTERACT_CHAT", "INTERACT_SPEAK", "INTERACT_HELLO",
    "INTERACT_DEFUSE", "INTERACT_CALM", "INTERACT_CALM_DOWN", "INTERACT_DEESCALATE", "INTERACT_DE_ESCALATE",
    "INTERACT_APOLOGIZE", "INTERACT_APOLOGISE", "INTERACT_POSITIVE", "INTERACT_FRIENDLY", "INTERACT_REASSURE",
    "INTERACT_GREET_FRIENDLY", "INTERACT_SMALLTALK", "INTERACT_SMALL_TALK", "INTERACT_RESPOND", "INTERACT_ASK",
}
local NOMS_SONDE_SEULEMENT = {
    "INTERACT_PROVOKE", "INTERACT_TAUNT", "INTERACT_ANTAGONIZE", "INTERACT_INSULT", "INTERACT_NEGATIVE",
    "INTERACT_THREATEN", "INTERACT_INTIMIDATE", "INTERACT_OPEN",
}
local LIBELLES: { number } = {}
local libelles_sondes = false
local function sonder_libelles()
    local trouves = {}
    local function lire(nom: string): string?
        local out = buffer.create(256)
        local ok, n = appel("VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", vise.joaat(nom), out, 256)
        if ok and type(n) == "number" and n > 0 then
            return buffer.readstring(out, 0, n)
        end
        return nil
    end
    for _, nom in NOMS_POSITIFS do
        local txt = lire(nom)
        if txt ~= nil then
            table.insert(LIBELLES, vise.joaat(nom))
            table.insert(trouves, nom .. "=" .. txt)
        end
    end
    for _, nom in NOMS_SONDE_SEULEMENT do
        local txt = lire(nom)
        if txt ~= nil then
            table.insert(trouves, nom .. "=" .. txt .. " (non remplacé)")
        end
    end
    log("libellés du focus : " .. (if #trouves > 0 then table.concat(trouves, ", ") else "aucun trouvé"))
end
local REPONSE_POSITIVE = "0x14C1554868ED714E" -- PED::GET_IS_PED_RESPONDING_TO_POSITIVE_INTERACTION
local libelle_pose: string? = nil -- nom du lieu dont le texte est en place
local reponse_avant = false

local function tampon(s: string): buffer
    local b = buffer.create(#s + 1)
    buffer.writestring(b, 0, s)
    return b
end

local function poser_libelle(poste: Poste)
    local texte = string.format("ONE ROOM ($%d)", PRIX[poste.lieu.niveau] or PRIX.motel)
    for _, l in LIBELLES do
        appel("VISE::_SET_TEXT_LABEL", "u32,buf->b", l, tampon(texte))
    end
    libelle_pose = poste.lieu.nom
end

local function retirer_libelle()
    if libelle_pose ~= nil then
        for _, l in LIBELLES do
            appel("VISE::_CLEAR_TEXT_LABEL", "u32->b", l)
        end
        libelle_pose = nil
    end
end


-- À chaque image : renvoie le poste dont la chambre vient d'être demandée, sinon nil.
-- Le réceptionniste, c'est le personnage que le joueur cible (L2) s'il se tient à moins de 3 m de
-- la place de l'accueil. Choisir l'action fait souvent tomber le ciblage : on continue donc de
-- guetter la réponse pendant quelques secondes après. Deux signes de choix, le premier qui vient :
-- le réceptionniste répond positivement, ou le joueur se met à parler (sa réplique « Talk »).
local PAROLE_EN_COURS = "0x56C92433B5671DD7" -- AUDIO::_GET_PLAYING_SPEECH_CONTEXT (ped -> hash)
local GUET = 4.0
local cible_avant: string? = nil
local dernier_poste: Poste? = nil
local depuis_focus = math.huge
local parole_avant = 0
local diag_avant = ""

local function parole(ped: string): number
    local ok, h = appel(PAROLE_EN_COURS, "h->u32", ped)
    return if ok and type(h) == "number" then h else 0
end

local function focus(joueur_ped: string, dt: number): Poste?
    local cible = cible_du_joueur()
    local vise_poste: Poste? = nil
    if cible ~= nil and cible ~= joueur_ped then
        local cx, cy = position(cible)
        if cx ~= nil and cy ~= nil then
            for _, poste in postes do
                local a = poste.lieu.accueil :: Accueil
                if distance2d(cx, cy, a.x, a.y) <= 3.0 then
                    vise_poste = poste
                    poste.ped = cible
                    break
                end
            end
        end
    end
    if cible ~= cible_avant then
        if cible ~= nil then
            local cx, cy, cz = position(cible)
            -- Diagnostic « staff » : modèle, scénario, groupe, lieu le plus proche.
            local _, modele = appel("ENTITY::GET_ENTITY_MODEL", "h->u32", cible)
            local _, scen = appel("PED::IS_PED_USING_ANY_SCENARIO", "h->b", cible)
            local _, actif = appel("TASK::IS_PED_ACTIVE_IN_SCENARIO", "h->b", cible)
            local _, immobile = appel("TASK::IS_PED_STILL", "h->b", cible)
            local _, groupe = appel("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", cible)
            local proche, dmin = "?", math.huge
            for _, l in LIEUX do
                local d = distance2d(cx or 0, cy or 0, l.x, l.y)
                if d < dmin then proche, dmin = l.nom, d end
            end
            for _, v in A_VISITER do
                local d = distance2d(cx or 0, cy or 0, v.x, v.y)
                if d < dmin then proche, dmin = v.nom, d end
            end
            log(string.format("focus sur un personnage à %.2f %.2f %.2f%s | modèle %s scénario %s/%s immobile %s groupe %s | %s à %.0f m",
                cx or 0, cy or 0, cz or 0,
                if vise_poste ~= nil then " : réceptionniste de " .. vise_poste.lieu.nom else "",
                if type(modele) == "number" then string.format("0x%08X", modele) else tostring(modele),
                tostring(scen), tostring(actif), tostring(immobile),
                if type(groupe) == "number" then string.format("0x%08X", groupe) else tostring(groupe),
                proche, dmin))
            local function hx(v: any): string
                return if type(v) == "number" then string.format("0x%08X", v) else tostring(v)
            end
            local _, role = appel("PED::_GET_PED_ROLE", "h->u32", cible)
            local _, zone = appel("PED::_GET_ROLE_AREA_AMBIENT_TYPE_OF_PED", "h->i32", cible)
            local _, perso = appel("PED::_GET_PED_PERSONALITY", "h->u32", cible)
            local _, iperso = appel("PED::_GET_PED_INTERACTION_PERSONALITY", "h->i32", cible)
            local _, popu = appel("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", cible)
            local _, activite = appel("PED::_GET_SCHEDULE_ACTIVITY_OF_PED", "h->i32", cible)
            log(string.format("  rôle %s | ambiance %s | personnalité %s | interaction %s | population %s | activité %s",
                hx(role), tostring(zone), hx(perso), tostring(iperso), tostring(popu), tostring(activite)))
        end
        cible_avant = cible
    end

    if vise_poste ~= nil then
        if libelle_pose ~= vise_poste.lieu.nom then
            poser_libelle(vise_poste)
            -- Point de départ : ce qui se passait avant le choix.
            local ok, rep = appel(REPONSE_POSITIVE, "h,h->b", vise_poste.ped, joueur_ped)
            reponse_avant = ok and rep == true
            parole_avant = parole(joueur_ped)
        end
        dernier_poste = vise_poste
        depuis_focus = 0
    else
        depuis_focus += dt
        if depuis_focus > GUET then
            dernier_poste = nil
            reponse_avant = false
            retirer_libelle()
            return nil
        end
    end

    local poste = dernier_poste
    if poste == nil or poste.ped == nil then
        return nil
    end
    local ok, rep = appel(REPONSE_POSITIVE, "h,h->b", poste.ped, joueur_ped)
    local reponse = ok and rep == true
    local p = parole(joueur_ped)
    local diag = string.format("réponse %s/%s, parole du joueur 0x%08X", tostring(ok), tostring(rep), p)
    if diag ~= diag_avant then
        log("guet " .. poste.lieu.nom .. " : " .. diag)
        diag_avant = diag
    end
    local demande = (reponse and not reponse_avant) or (p ~= 0 and p ~= parole_avant)
    reponse_avant = reponse
    parole_avant = p
    if demande then
        dernier_poste = nil
        return poste
    end
    return nil
end

-- Toutes les demi-secondes, pour un poste proche du joueur.
local function surveiller(poste: Poste, joueur_ped: string)
    local a = poste.lieu.accueil :: Accueil
    if valide(poste.ped) then
        local x, y = position(poste.ped :: string)
        local _, mort = appel("ENTITY::IS_ENTITY_DEAD", "h,b->b", poste.ped, false)
        -- 21/12 : un responsable désigné (F8) le reste même s'il fait sa ronde (jusqu'à 80 m de l'accueil).
        local garde = if a.modele ~= nil then 80.0 else CHERCHE_RAYON + 1.0
        if mort ~= true and x ~= nil and y ~= nil and distance2d(x, y, a.x, a.y) <= garde then
            return
        end
    end
    local ped = receptionniste_a(a, joueur_ped)
    if ped ~= nil then
        brancher(poste, ped)
    elseif poste.ped ~= nil or poste.invite ~= nil then
        liberer(poste)
    end
end

-- ---------------------------------------------------------------------------------------------
-- La nuit
-- ---------------------------------------------------------------------------------------------
type Etape = "eveille" | "ciel" | "endormissement" | "nuit" | "reveil"
local etape: Etape = "eveille"
local chrono = 0.0
local noir = 0.0
local sauvegarde_ok = false
local reveil_voulu = REVEILS[1].heure
local niveau_nuit = "motel"

local function dormir(ped: string)
    -- Avance jusqu'à la prochaine fois qu'il est cette heure-là (le lendemain si elle est passée).
    local _, avant = appel("CLOCK::GET_CLOCK_HOURS", "->i32")
    appel("CLOCK::ADVANCE_CLOCK_TIME_TO", "i32,i32,i32->", reveil_voulu, 0, 0)
    local ok_h, h = appel("CLOCK::GET_CLOCK_HOURS", "->i32")
    if not ok_h or h ~= reveil_voulu then
        appel("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", reveil_voulu, 0, 0, false)
        log("heure réglée directement")
    end
    log(string.format("réveil : %s h -> %d h", tostring(avant), reveil_voulu))
    local ok_max, max = appel("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
    if ok_max and type(max) == "number" and max > 0 then
        appel("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", ped, max, AUCUN, false, false)
    end
    -- Une vraie nuit efface la fatigue du jeu (attribut SA_Fatigued = 10, cf. besoins.luau).
    local okp, idx = appel("PLAYER::GET_PLAYER_INDEX", "->i32")
    local okc, perso = appel("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", if okp and type(idx) == "number" then idx else 0)
    local oke, emp = appel("0x0CDE8ACB5D22736D", "u32->i32", if okc and type(perso) == "number" then perso else 0)
    if oke and type(emp) == "number" and emp >= 0 then
        appel("PLAYER::_SET_CHARACTER_STAT_VALUE", "i32,i32,i32->", emp, 10, 0)
        log("fatigue effacée")
    end
end
local function sauvegarder()
    local ok_s, accepte = appel("MISC::_REQUEST_SCRIPT_SAVE", "->b")
    sauvegarde_ok = ok_s and accepte == true
    log("nuit passée, sauvegarde " .. (if sauvegarde_ok then "demandée" else "refusée par le jeu"))
end

local function sauvegarde_en_cours(): boolean
    local ok, encours = appel("MISC::_IS_SAVE_IN_PROGRESS", "->b")
    return ok and encours == true
end

-- Pas assez en liquide (ou portefeuille vide : le jeu retire alors l'objet « argent ») : la nuit est
-- réglée par carte, sur le compte en banque, comme les amendes du mod police.
local BANQUE = 0x545AA73A -- PATHSET_PLAYER_CURRENCY_BANK
local function payer(ped: string, lieu: Lieu): boolean
    local prix = PRIX[lieu.niveau] or PRIX.motel
    local a = argent(ped)
    local porte, moyen = PORTEFEUILLE, "liquide"
    if a == nil or a < prix then
        local okb, b = appel("VISE::_ADD_CASH", "u32,i64->i64", BANQUE, 0)
        if not okb or type(b) ~= "number" or b < prix then
            log(string.format("pas assez d'argent à %s : liquide %s, banque %s / %d $", lieu.nom, tostring(a),
                tostring(if okb then b else nil), prix))
            -- Encadré d'aide du jeu, sur le côté gauche.
            pcall((vise :: any).gameui.notice, "tip", string.format("Not enough money: the room costs $%d.", prix), "", nil, 5)
            return false
        end
        porte, moyen = BANQUE, "carte"
    end
    local ok, reste = appel("VISE::_ADD_CASH", "u32,i64->i64", porte, -prix)
    if not ok or type(reste) ~= "number" or reste < 0 then
        log("paiement refusé par le jeu à " .. lieu.nom)
        return false
    end
    log(string.format("nuit payée à %s : %d $ par %s (reste %d $)", lieu.nom, prix, moyen, reste))
    return true
end

vise.ui.on_hud(function()
    if noir > 0 then
        local w, h = vise.ui.viewport_size()
        if w > 0 and h > 0 then
            vise.ui.draw_rect(0, 0, w, h, 0, 0, 0, noir)
        end
    end
end)

-- ---------------------------------------------------------------------------------------------
-- Repérage
-- ---------------------------------------------------------------------------------------------
local reperage_chrono = 0.0
local f8_avant = false

-- Repérage : F6 téléporte au lieu suivant de la liste A_VISITER. Sans altitude connue, le joueur est
-- d'abord immobilisé en l'air au-dessus du lieu le temps que le décor se charge, puis posé sur le
-- premier sol trouvé en partant d'en bas (la rue plutôt que le toit).
local GELER = "0x294E68AB82610485" -- ENTITY::FREEZE_ENTITY_POSITION (h,b->), le vrai (docs VISE)
local tp_avant = false
local prochain_tp = 1
type Atterrissage = { x: number, y: number, nom: string, depart: { number }, attente: number, z: number? }
local atterrissage: Atterrissage? = nil

local function teleport_suivant(ped: string)
    if #A_VISITER == 0 then
        log("REPERAGE plus aucun lieu à vérifier")
        return
    end
    if prochain_tp > #A_VISITER then
        prochain_tp = 1 -- la liste a raccourci (lieux validés avec F2/F8)
    end
    local l = A_VISITER[prochain_tp]
    prochain_tp = prochain_tp % #A_VISITER + 1
    if l.z ~= nil then
        local ok = ViseHelpers.teleport_entity(ped, l.x, l.y, (l.z :: number) + 0.5)
        log(string.format("REPERAGE téléportation vers %s (%s)", l.nom, if ok then "ok" else "refusée"))
        return
    end
    local ox, oy, oz = position(ped)
    appel(GELER, "h,b->", ped, true)
    ViseHelpers.teleport_entity(ped, l.x, l.y, 300.0)
    atterrissage = { x = l.x, y = l.y, nom = l.nom, depart = { ox or l.x, oy or l.y, oz or 300.0 }, attente = 0 }
    log("REPERAGE téléportation vers " .. l.nom .. " : chargement du décor…")
end

local function poser_au_sol(ped: string, dt: number)
    local a = atterrissage :: Atterrissage
    a.attente += dt
    if a.attente < 2.5 then
        -- Laisser le décor se charger : trop tôt, seuls les toits des immeubles répondent.
        pcall(vise.native.call, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", a.x, a.y, 20.0)
        return
    end
    for _, h in { 20.0, 200.0, 320.0 } do -- le sol peut être en montagne
        pcall(vise.native.call, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", a.x, a.y, h)
    end
    local z, exact = WorldNav.resolve_ground_z(a.x, a.y, 0.0, 0.0, {
        probe_offsets = { 12, 25, 45, 70, 100, 150, 220, 280, 350, 450 }, fallback_heights = {}, use_approx_fallback = false,
    })
    if a.z ~= nil then
        z, exact = a.z - 1, true -- place déjà connue
    end
    if exact then
        ViseHelpers.teleport_entity(ped, a.x, a.y, z + 1.0)
        appel(GELER, "h,b->", ped, false)
        log(string.format("REPERAGE arrivé à %s (sol à %.1f m)", a.nom, z))
        atterrissage = nil
    elseif a.attente > 14.0 then
        ViseHelpers.teleport_entity(ped, a.depart[1], a.depart[2], a.depart[3])
        appel(GELER, "h,b->", ped, false)
        log("REPERAGE sol introuvable à " .. a.nom .. " : retour au point de départ")
        atterrissage = nil
    end
end

-- F8 face au réceptionniste d'un hôtel qui n'est pas encore connu : on l'ajoute aussitôt (invite
-- « ONE ROOM », icône) et on le garde pour les prochaines parties. Nom provisoire, prix « hotel ».
local designer_responsable: (string, number, number, number, string) -> ()
-- 21/12 : F8 face à quelqu'un, dans un lieu déjà connu ajouté en jeu : il devient le responsable du
-- lieu (son modèle est retenu). L'invite ne va plus qu'à lui, même quand il se déplace.
designer_responsable = function(ped: string, x: number, y: number, z: number, nom: string)
    local liste = vise.storage.get("ajoutes")
    local entree = nil
    if type(liste) == "table" then
        for _, e in liste do
            if e.nom == nom and e.pnj ~= true then
                entree = e
            end
        end
    end
    if entree == nil then
        log("F8 : " .. nom .. " est déjà connu (responsable modifiable seulement pour les lieux ajoutés avec F8)")
        return
    end
    local rh = cap(ped)
    local r, dmin = nil, 4.0
    for combo = 0, 63 do
        local function b(bit: number): boolean
            return bit32.band(combo, bit) ~= 0
        end
        local sortie = buffer.create(16)
        local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            x, y, z, 4.0, b(1), b(2), sortie, b(4), b(8), b(16), b(32))
        if ok and trouve == true then
            local autre = buffer.readstring(sortie, 0, 16)
            if autre ~= AUCUN and autre ~= ped then
                local ax, ay = position(autre)
                if ax ~= nil and ay ~= nil then
                    local devant = (ax - x) * -math.sin(rh) + (ay - y) * math.cos(rh)
                    local d = distance2d(x, y, ax, ay)
                    if devant > 0.3 and d < dmin then
                        r, dmin = autre, d
                    end
                end
            end
        end
    end
    if r == nil then
        log("F8 : personne devant vous à moins de 4 m")
        return
    end
    local m = modele_de(r)
    if m == nil then
        return
    end
    entree.modele = m
    vise.storage.set("ajoutes", liste)
    local a = ACCUEILS[nom]
    if a ~= nil then
        a.modele = m
    end
    local poste = postes[nom]
    if poste ~= nil then
        brancher(poste, r)
    end
    log(string.format("F8 : responsable de %s désigné (modèle %s)", nom, m))
end
local function personne_devant(ped: string, x: number, y: number, z: number): string?
    local r, dmin = nil, 4.0
    for combo = 0, 63 do
        local function b(bit: number): boolean
            return bit32.band(combo, bit) ~= 0
        end
        local sortie = buffer.create(16)
        local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            x, y, z, 4.0, b(1), b(2), sortie, b(4), b(8), b(16), b(32))
        if ok and trouve == true then
            local autre = buffer.readstring(sortie, 0, 16)
            if autre ~= AUCUN and autre ~= ped then
                local ax, ay = position(autre)
                local h = cap(ped)
                if ax ~= nil and ay ~= nil and (ax - x) * -math.sin(h) + (ay - y) * math.cos(h) > 0.3 and distance2d(x, y, ax, ay) < dmin then
                    r, dmin = autre, distance2d(x, y, ax, ay)
                end
            end
        end
    end
    return r
end
local function ajouter_hotel(ped: string, x: number, y: number, z: number)
    for _, l in LIEUX do
        if distance2d(x, y, l.x, l.y) < 30 then
            designer_responsable(ped, x, y, z, l.nom)
            return
        end
    end
    -- Le personnage le plus proche à moins de 4 m, toutes options de recherche essayées (le jeu écarte
    -- certains employés selon les options ; relevé du 21/12 : options 17 pour un réceptionniste).
    local r = AUCUN
    local dmin = 4.0
    for combo = 0, 63 do
        local function b(bit: number): boolean
            return bit32.band(combo, bit) ~= 0
        end
        local sortie = buffer.create(16)
        local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            x, y, z, 4.0, b(1), b(2), sortie, b(4), b(8), b(16), b(32))
        if ok and trouve == true then
            local autre = buffer.readstring(sortie, 0, 16)
            if autre ~= AUCUN and autre ~= ped then
                local ax, ay = position(autre)
                -- Seulement devant le joueur (le réceptionniste est en face, de l'autre côté du comptoir).
                local rh = cap(ped) -- le cap du jeu est en radians (relevé le 21/12)
                local devant = if ax ~= nil and ay ~= nil then (ax - x) * -math.sin(rh) + (ay - y) * math.cos(rh) else -1
                if ax ~= nil and ay ~= nil and devant > 0.3 and distance2d(x, y, ax, ay) < dmin then
                    r, dmin = autre, distance2d(x, y, ax, ay)
                end
            end
        end
    end
    if r == AUCUN then
        log("ajout : aucun personnage devant vous à moins de 4 m (sans réceptionniste : F2 pour en placer un)")
        return
    end
    local rx, ry, rz = position(r)
    if rx == nil or ry == nil or rz == nil then
        return
    end
    local liste = vise.storage.get("ajoutes")
    if type(liste) ~= "table" then
        liste = {}
    end
    -- Nom et catégorie : le lieu de la liste à visiter le plus proche (à moins de 150 m), sinon provisoire.
    local nom, niveau = string.format("Hotel %d", #liste + 1), "hotel"
    local iv, dv = nil, 150.0
    for i, v in A_VISITER do
        local dd = distance2d(x, y, v.x, v.y)
        if dd < dv then
            iv, dv = i, dd
        end
    end
    if iv ~= nil then
        nom, niveau = A_VISITER[iv].nom, A_VISITER[iv].niveau or "hotel"
        table.remove(A_VISITER, iv)
    end
    local h = { nom = nom, x = rx, y = ry, z = rz, cx = x, cy = y, cz = z, niveau = niveau }
    table.insert(liste, h)
    vise.storage.set("ajoutes", liste)
    ACCUEILS[nom] = { x = rx, y = ry, z = rz, cx = x, cy = y, cz = z }
    local lieu: Lieu = { nom = nom, x = x, y = y, z = z, niveau = niveau, accueil = ACCUEILS[nom] }
    table.insert(LIEUX, lieu)
    postes[nom] = { lieu = lieu, ped = nil, invite = nil }
    icones_a_refaire = true
    log(string.format("ajout : %s (réceptionniste %.2f %.2f %.2f, client %.2f %.2f %.2f)", nom, rx, ry, rz, x, y, z))
end

-- F2 debout à la place du réceptionniste, tourné vers le comptoir : on y placera un réceptionniste
-- (apparaît à l'approche, disparaît loin). Le client se tient 1,6 m devant.
local function placer_receptionniste(ped: string)
    local x, y, z = position(ped)
    if x == nil or y == nil or z == nil then
        return
    end
    local h = cap(ped)
    -- 21/12 : F2 près d'un de nos réceptionnistes le déplace ici (au lieu de refuser).
    for _, n in NOS_RECEPTIONNISTES do
        if distance2d(x, y, n.x, n.y) < 30 then
            local cx, cy = x - math.sin(h) * 1.6, y + math.cos(h) * 1.6
            local liste = vise.storage.get("ajoutes")
            if type(liste) == "table" then
                for _, e in liste do
                    if e.nom == n.nom then
                        e.x, e.y, e.z, e.cx, e.cy, e.cz, e.cap = x, y, z, cx, cy, z, h
                    end
                end
                vise.storage.set("ajoutes", liste)
            end
            n.x, n.y, n.z, n.cap = x, y, z, h
            local a = ACCUEILS[n.nom]
            if a ~= nil then
                a.x, a.y, a.z, a.cx, a.cy, a.cz = x, y, z, cx, cy, z
            end
            for _, l in LIEUX do
                if l.nom == n.nom then
                    l.x, l.y, l.z = cx, cy, z
                end
            end
            if n.ped ~= nil then
                troupe:delete(n.ped)
                n.ped = nil
            end
            log(string.format("F2 : réceptionniste de %s déplacé (%.2f %.2f %.2f)", n.nom, x, y, z))
            return
        end
    end
    for _, l in LIEUX do
        if distance2d(x, y, l.x, l.y) < 30 then
            log("F2 : déjà un hôtel ici (" .. l.nom .. ")")
            return
        end
    end
    local r = h -- radians
    local cx, cy = x - math.sin(r) * 1.6, y + math.cos(r) * 1.6
    local liste = vise.storage.get("ajoutes")
    if type(liste) ~= "table" then
        liste = {}
    end
    local nom, niveau = string.format("Hotel %d", #liste + 1), "hotel"
    local iv, dv = nil, 150.0
    for i, v in A_VISITER do
        local dd = distance2d(x, y, v.x, v.y)
        if dd < dv then
            iv, dv = i, dd
        end
    end
    if iv ~= nil then
        nom, niveau = A_VISITER[iv].nom, A_VISITER[iv].niveau or "hotel"
        table.remove(A_VISITER, iv)
    end
    table.insert(liste, { nom = nom, x = x, y = y, z = z, cx = cx, cy = cy, cz = z, niveau = niveau, pnj = true, cap = h })
    vise.storage.set("ajoutes", liste)
    ACCUEILS[nom] = { x = x, y = y, z = z, cx = cx, cy = cy, cz = z }
    local lieu: Lieu = { nom = nom, x = cx, y = cy, z = z, niveau = niveau, accueil = ACCUEILS[nom] }
    table.insert(LIEUX, lieu)
    postes[nom] = { lieu = lieu, ped = nil, invite = nil }
    table.insert(NOS_RECEPTIONNISTES, { nom = nom, x = x, y = y, z = z, cap = h, ped = nil, attente = false, niveau = niveau })
    icones_a_refaire = true
    log(string.format("F2 : réceptionniste placé à %s (%.2f %.2f %.2f, cap %.0f)", nom, x, y, z, h))
end

-- Nos réceptionnistes attendent comme les gens du jeu, au hasard, avec ses scénarios (codes : catalogue de Kerosene).
-- Refusée par le jeu : une autre ; la dernière de la liste est sûre.
local ACTIVITES = {
    { nom = "stand_cellphone", code = 0xA98783F1 },
    { nom = "stand_smoke", code = 0x53C5566F, dehors = true },
    { nom = "stand_armscrossed", code = 0x240964F6 },
    { nom = "stand_wait", code = 0xC6315488 },
    { nom = "stand_read_magazine", code = 0x45252D74 },
    { nom = "stand_drink", code = 0x68AA60CB },
    { nom = "stand_generic", code = 0x219B88D6 },
}
local function tirer_activite(n: NotreReceptionniste)
    local avant = n.essai
    repeat
        n.essai = math.random(#ACTIVITES)
    until n.essai ~= avant and not (ACTIVITES[n.essai :: number].dehors and n.niveau ~= "motel")
    n.change = 60 + math.random() * 120 -- s avant d'en changer
end

local function lancer_activite(n: NotreReceptionniste)
    local p = n.ped
    local i = n.essai
    if p == nil or i == nil then
        return
    end
    local a = ACTIVITES[((i - 1) % #ACTIVITES) + 1]
    appel("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", p, a.code, -1, true, 0, -1.0, false)
    n.verif = 3.0 -- secondes laissées au jeu pour amener l'accessoire et commencer
end

local function verifier_activite(n: NotreReceptionniste)
    local p = n.ped
    if p == nil or n.essai == nil then
        return
    end
    if n.verif == nil then
        -- Il change de temps en temps, jamais pendant qu'on lui parle.
        if n.change ~= nil and not Liste.vise() then
            n.change -= 0.5
            if n.change <= 0 then
                n.refus = 0
                tirer_activite(n)
                lancer_activite(n)
            end
        end
        return
    end
    -- Un passage dure 0,5 s, mais 0,15 s quand on vise : compté en passages, tout était « refusé » dès qu'on visait le gérant (29/12).
    n.verif -= if Liste.vise() then 0.15 else 0.5
    if n.verif > 0 then
        return
    end
    local _, occupe = appel("PED::IS_PED_USING_ANY_SCENARIO", "h->b", p)
    local a = ACTIVITES[((n.essai - 1) % #ACTIVITES) + 1]
    if occupe == true then
        log("gérant de " .. n.nom .. " : " .. a.nom)
        n.verif = nil
        return
    end
    log("gérant de " .. n.nom .. " : « " .. a.nom .. " » refusé par le jeu")
    n.refus = (n.refus or 0) + 1
    if n.refus > #ACTIVITES then
        n.verif, n.change = nil, nil -- rien ne prend : il reste debout
        return
    end
    n.essai = n.essai :: number % #ACTIVITES + 1
    lancer_activite(n)
end

-- 21/12 : nos réceptionnistes prennent l'apparence d'un passant du coin (un modèle différent par hôtel).
local function modele_du_coin(x: number, y: number, z: number): string?
    local _, moi = appel("PLAYER::PLAYER_PED_ID", "->h")
    local nos: { [string]: boolean } = {}
    for _, n in NOS_RECEPTIONNISTES do
        if n.ped ~= nil then
            nos[n.ped] = true
        end
    end
    for _, rayon in { 40.0, 80.0, 150.0 } do
        for combo = 0, 63 do
            local function b(bit: number): boolean
                return bit32.band(combo, bit) ~= 0
            end
            local sortie = buffer.create(16)
            local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
                x, y, z, rayon, b(1), b(2), sortie, b(4), b(8), b(16), b(32))
            if ok and trouve == true then
                local autre = buffer.readstring(sortie, 0, 16)
                if autre ~= AUCUN and autre ~= moi and not nos[autre] then
                    local _, humain = appel("PED::IS_PED_HUMAN", "h->b", autre)
                    local _, flic = appel("PED::IS_PED_A_COP", "h->b", autre)
                    local okm, m = appel("ENTITY::GET_ENTITY_MODEL", "h->u64", autre)
                    if humain ~= false and flic ~= true and okm and type(m) == "string" and #m > 2 then
                        return (string.gsub(string.upper(m), "^0X", "0x"))
                    end
                end
            end
        end
    end
    return nil
end

local function retenir_modele(nom: string, modele: string)
    local liste = vise.storage.get("ajoutes")
    if type(liste) ~= "table" then
        return
    end
    for _, h in liste do
        if h.nom == nom then
            h.modele = modele
        end
    end
    vise.storage.set("ajoutes", liste)
end

-- Une place dehors, au sol, hors de la route, près de ce point : demandée au jeu, à la hauteur du joueur.
local function place_dehors(x: number, y: number, z: number): (number?, number, number)
    local b = buffer.create(32)
    for _, r in { 0, 8, 16, 24 } do
        for k = 0, (if r == 0 then 0 else 7) do
            local a = k * math.pi / 4
            buffer.fill(b, 0, 0)
            local ok, oui = appel("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", x + math.cos(a) * r, y + math.sin(a) * r, z, true, b, 12)
            if not ok then
                log("recherche d'une place refusée : " .. tostring(oui))
                return nil, 0, 0
            end
            local sx, sy, sz = buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8)
            if oui == true and sx == sx and sy == sy and sz == sz and distance2d(sx, sy, x, y) < 35 and math.abs(sz - z) < 8 then
                local okr, route = appel("PATH::IS_POINT_ON_ROAD", "v3->b", sx, sy, sz)
                local oki, dedans = appel("INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", sx, sy, sz + 1)
                if okr and route ~= true and oki and (dedans == 0 or dedans == -1) then
                    return sx, sy, sz
                end
            end
        end
    end
    return nil, 0, 0
end
local function refaire_icones()
    pcall(GameUI.map.clear, "motels_hotels")
    table.clear(icones_posees)
    icones_a_refaire = true
end
local function poser_nouveaux(px: number, py: number, pz: number)
    for i = #A_POSER, 1, -1 do
        local s = A_POSER[i]
        local d = distance2d(px, py, s.x, s.y)
        if d > 200 then
            s.essais = 0
        elseif d < 70 and s.essais < 30 then
            s.essais += 1
            local x, y, z = place_dehors(s.x, s.y, pz)
            if x ~= nil then
                local dx, dy = x - s.x, y - s.y -- dos au bâtiment ; sinon, face à vous
                if dx * dx + dy * dy < 1 then
                    dx, dy = px - x, py - y
                end
                local l = math.max(math.sqrt(dx * dx + dy * dy), 0.01)
                local h = math.atan2(-dx, dy) % (2 * math.pi)
                local cx, cy, hz = x + dx / l * 1.6, y + dy / l * 1.6, z + 1
                local liste = vise.storage.get("ajoutes")
                if type(liste) ~= "table" then
                    liste = {}
                end
                table.insert(liste, { nom = s.nom, x = x, y = y, z = hz, cx = cx, cy = cy, cz = hz, niveau = "motel", pnj = true, cap = h, sol = true })
                vise.storage.set("ajoutes", liste)
                ACCUEILS[s.nom] = { x = x, y = y, z = hz, cx = cx, cy = cy, cz = hz }
                for _, lieu in LIEUX do
                    if lieu.nom == s.nom then
                        lieu.x, lieu.y, lieu.z, lieu.accueil = cx, cy, hz, ACCUEILS[s.nom]
                        postes[s.nom] = { lieu = lieu, ped = nil, invite = nil }
                    end
                end
                table.insert(NOS_RECEPTIONNISTES, { nom = s.nom, x = x, y = y, z = hz, cap = h, ped = nil, attente = false, niveau = "motel", sol = true })
                table.remove(A_POSER, i)
                refaire_icones()
                log(string.format("nouveau : %s, place trouvée à %.2f %.2f %.2f, à %.0f m du point", s.nom, x, y, z, distance2d(x, y, s.x, s.y)))
            elseif s.essais == 30 then
                log("nouveau : aucune place trouvée à " .. s.nom)
            end
        end
    end
end

-- Fait apparaître nos réceptionnistes près du joueur, et les retire quand il s'éloigne.
local function suivre_nos_receptionnistes(px: number, py: number)
    for _, n in NOS_RECEPTIONNISTES do
        local d = distance2d(px, py, n.x, n.y)
        local p = n.ped
        if p ~= nil and not valide(p) then
            n.ped, p = nil, nil
        end
        if p ~= nil then
            verifier_activite(n)
            local qx, qy = position(p)
            if qx ~= nil and qy ~= nil and distance2d(qx, qy, n.x, n.y) > 4 then
                -- parti trop loin (scénario qui marche, bousculade…) : on le remet à sa place
                log(string.format("réceptionniste de %s parti à %.0f m : remis à sa place", n.nom, distance2d(qx, qy, n.x, n.y)))
                troupe:delete(p)
                n.ped, p = nil, nil
            end
        end
        if d < 80 and p == nil and not n.attente then
            n.attente = true
            -- 21/12 : seuls les motels (40 $) ont un réceptionniste du coin ; les hôtels gardent le modèle d'hôtel.
            local motel = n.niveau == "motel"
            if motel and n.modele == nil then
                n.modele = modele_du_coin(n.x, n.y, n.z)
                if n.modele ~= nil then
                    retenir_modele(n.nom, n.modele)
                    log("réceptionniste de " .. n.nom .. " : apparence d'un passant du coin (" .. n.modele .. ")")
                end
            end
            troupe:spawn_async({
                model = n.modele or MODELE_RECEPTIONNISTE, x = n.x, y = n.y, z = n.z, heading = n.cap,
                snap_ground = n.sol == true, mission_entity = true, behavior = "none", -- z exact : pris aux pieds du joueur (F2)
            }, function(r: string?, err: string?)
                n.attente = false
                if r == nil then
                    log("réceptionniste de " .. n.nom .. " pas apparu : " .. tostring(err))
                    return
                end
                n.ped = r
                appel("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", r, true)
                local rx, ry, rz = position(r)
                log(string.format("réceptionniste de %s apparu à %.2f %.2f %.2f (prévu %.2f %.2f %.2f)", n.nom,
                    rx or 0, ry or 0, rz or 0, n.x, n.y, n.z))
                n.refus = 0
                tirer_activite(n)
                lancer_activite(n)
            end)
        elseif d > 150 and p ~= nil then
            troupe:delete(p)
            n.ped = nil
        end
    end
end

-- Choix des nouveaux hôtels, depuis le menu de VISE (page « Tests: Hotels », 28/12) ----------------------------
local ALLURES = { MODELE_RECEPTIONNISTE, "0xD224E0DA84676162", "0x6F4A92E77592F563", "0x562F1C8B273BBE42", "0xF1F759215C74173A", "0x78B6B933319EC8CA" }
local NIVEAUX = { "motel", "hotel", "luxe" }
local tour = 0
local function dire(m: string)
    log("choix : " .. m)
    pcall((vise :: any).gameui.notice, "tip", m, "", nil, 5)
end
local function indice_de(l: any, nom: string): number?
    for i, e in l do
        if e.nom == nom then
            return i
        end
    end
    return nil
end
local function liste_ajoutes(): any
    local l = vise.storage.get("ajoutes")
    return if type(l) == "table" then l else {}
end
local function ici(): (any, string?, number, number, number)
    local ped = joueur()
    if ped == nil or etape ~= "eveille" or atterrissage ~= nil or not a_pied(ped) then
        return nil, nil, 0, 0, 0
    end
    local x, y, z = position(ped)
    if x == nil or y == nil or z == nil then
        return nil, nil, 0, 0, 0
    end
    local le, dmin = nil, 250.0
    for _, s in NOUVEAUX do
        local i = indice_de(LIEUX, s.nom)
        if i ~= nil then
            local d = math.min(distance2d(x, y, s.x, s.y), distance2d(x, y, LIEUX[i].x, LIEUX[i].y))
            if d < dmin then
                le, dmin = s, d
            end
        end
    end
    if le == nil then
        dire("No new hotel around here.")
    end
    return le, ped, x, y, z
end
-- Oublie le gérant et l'accueil de cet hôtel ; son icône reste.
local function vider(nom: string)
    local i = indice_de(NOS_RECEPTIONNISTES, nom)
    if i ~= nil then
        local p = NOS_RECEPTIONNISTES[i].ped
        if p ~= nil then
            pcall(function() troupe:delete(p) end)
        end
        table.remove(NOS_RECEPTIONNISTES, i)
    end
    if postes[nom] ~= nil then
        liberer(postes[nom])
        postes[nom] = nil
    end
    ACCUEILS[nom] = nil
    local k = indice_de(A_POSER, nom)
    if k ~= nil then
        table.remove(A_POSER, k)
    end
end
local function installer(e: any)
    vider(e.nom)
    local liste = liste_ajoutes()
    local i = indice_de(liste, e.nom)
    if i ~= nil then
        e.niveau = e.niveau or liste[i].niveau
        liste[i] = e
    else
        table.insert(liste, e)
    end
    e.niveau = e.niveau or "motel"
    vise.storage.set("ajoutes", liste)
    ACCUEILS[e.nom] = { x = e.x, y = e.y, z = e.z, cx = e.cx, cy = e.cy, cz = e.cz, modele = if e.pnj then nil else e.modele }
    local l = LIEUX[indice_de(LIEUX, e.nom) :: number]
    l.x, l.y, l.z, l.niveau, l.accueil = e.cx, e.cy, e.cz, e.niveau, ACCUEILS[e.nom]
    postes[e.nom] = { lieu = l, ped = nil, invite = nil }
    if e.pnj then
        table.insert(NOS_RECEPTIONNISTES, { nom = e.nom, x = e.x, y = e.y, z = e.z, cap = e.cap or 0, ped = nil, attente = false, modele = e.modele, niveau = e.niveau, sol = e.sol == true })
    end
    refaire_icones()
end
local function fiche_ici(): any
    local s = ici()
    if s == nil then
        return nil
    end
    local liste = liste_ajoutes()
    local i = indice_de(liste, s.nom)
    if i == nil then
        dire(s.nom .. ": no owner yet.")
        return nil
    end
    return table.clone(liste[i])
end
local COMMANDES: { [string]: () -> () } = {
    aller = function()
        local ped = joueur()
        if ped == nil or etape ~= "eveille" or atterrissage ~= nil or not a_pied(ped) or en_mission() then
            dire("On foot and outside missions only.")
            return
        end
        for _ = 1, #NOUVEAUX do
            tour = tour % #NOUVEAUX + 1
            local s = NOUVEAUX[tour]
            if choix_faits[s.nom] == nil then
                local a = ACCUEILS[s.nom]
                local ox, oy, oz = position(ped)
                local x, y = if a ~= nil then a.cx else s.x, if a ~= nil then a.cy else s.y
                appel(GELER, "h,b->", ped, true)
                ViseHelpers.teleport_entity(ped, x, y, if a ~= nil then a.cz + 30 else 300.0)
                atterrissage = { x = x, y = y, nom = s.nom, depart = { ox or x, oy or y, oz or 300.0 }, attente = 0, z = if a ~= nil then a.cz else nil }
                dire(string.format("%s (%d/%d)", s.nom, tour, #NOUVEAUX))
                return
            end
        end
        dire("Every new hotel is kept or removed.")
    end,
    gerant_ici = function()
        local s, ped, x, y, z = ici()
        if s ~= nil and ped ~= nil then
            local h = cap(ped)
            installer({ nom = s.nom, x = x, y = y, z = z, cx = x - math.sin(h) * 1.6, cy = y + math.cos(h) * 1.6, cz = z, pnj = true, cap = h })
            dire(s.nom .. ": the owner will stand here. Step aside.")
        end
    end,
    personne = function()
        local s, ped, x, y, z = ici()
        if s == nil or ped == nil then
            return
        end
        local p = personne_devant(ped, x, y, z)
        local px, py, pz
        if p ~= nil then
            px, py, pz = position(p)
        end
        local n = indice_de(NOS_RECEPTIONNISTES, s.nom)
        if p == nil or px == nil or py == nil or pz == nil or (n ~= nil and NOS_RECEPTIONNISTES[n].ped == p) then
            dire("Nobody else in front of you.")
            return
        end
        installer({ nom = s.nom, x = px, y = py, z = pz, cx = x, cy = y, cz = z, modele = modele_de(p) })
        dire(s.nom .. ": they run the place now.")
    end,
    allure = function()
        local e = fiche_ici()
        if e == nil then
            return
        elseif not e.pnj then
            dire("This owner belongs to the game.")
            return
        end
        local i = table.find(ALLURES, e.modele) or 0
        e.modele = ALLURES[i % #ALLURES + 1]
        installer(e)
        dire(string.format("%s: look %d of %d.", e.nom, i % #ALLURES + 1, #ALLURES))
    end,
    prix = function()
        local e = fiche_ici()
        if e ~= nil then
            e.niveau = NIVEAUX[(table.find(NIVEAUX, e.niveau) or 0) % #NIVEAUX + 1]
            installer(e)
            dire(string.format("%s: $%d a night.", e.nom, PRIX[e.niveau]))
        end
    end,
    garder = function()
        local e = fiche_ici()
        if e ~= nil then
            choix_faits[e.nom] = "garde"
            vise.storage.set("choix", choix_faits)
            dire(e.nom .. ": kept.")
        end
    end,
    retirer = function()
        local s = ici()
        if s == nil then
            return
        end
        vider(s.nom)
        local liste = liste_ajoutes()
        local i = indice_de(liste, s.nom)
        if i ~= nil then
            table.remove(liste, i)
            vise.storage.set("ajoutes", liste)
        end
        table.remove(LIEUX, indice_de(LIEUX, s.nom) :: number)
        choix_faits[s.nom] = "retire"
        vise.storage.set("choix", choix_faits)
        refaire_icones()
        dire(s.nom .. ": removed.")
    end,
    remettre = function()
        local n = 0
        for _, s in NOUVEAUX do
            if choix_faits[s.nom] == "retire" then
                n += 1
                s.essais = 0
                table.insert(A_POSER, s)
                table.insert(LIEUX, { nom = s.nom, x = s.x, y = s.y, z = 5, niveau = "motel" })
            end
            choix_faits[s.nom] = nil
        end
        vise.storage.set("choix", choix_faits)
        refaire_icones()
        dire(string.format("%d hotels are back. All five can be visited again.", n))
    end,
}
for nom, f in COMMANDES do
    vise.exports.provide("hotels." .. nom, function(): boolean
        local ok, err = pcall(f)
        if not ok then
            log("commande " .. nom .. " : " .. tostring(err))
        end
        return ok
    end)
end

local function reperage(dt: number, ped: string)
    if atterrissage ~= nil then
        poser_au_sol(ped, dt)
        return
    end
    local tp = false
    if tp and not tp_avant and a_pied(ped) then
        teleport_suivant(ped)
    end
    tp_avant = tp
    local x, y, z = position(ped)
    if x == nil or y == nil or z == nil then
        return
    end
    local h = cap(ped)
    local f8 = false
    local marque = f8 and not f8_avant
    f8_avant = f8
    reperage_chrono += dt
    if reperage_chrono < 2.0 and not marque then
        return
    end
    reperage_chrono = 0
    local proche, d = "?", math.huge
    for _, l in LIEUX do
        local dd = distance2d(x, y, l.x, l.y)
        if dd < d then
            proche, d = l.nom, dd
        end
    end
    for _, l in A_VISITER do
        local dd = distance2d(x, y, l.x, l.y)
        if dd < d then
            proche, d = l.nom, dd
        end
    end
    log(string.format("%s pos %.2f %.2f %.2f cap %.1f | proche : %s (%.0f m) | argent %s",
        if marque then "REPERE" else "reperage", x, y, z, h, proche, d, tostring(argent(ped))))
    if marque then
        ajouter_hotel(ped, x, y, z)
    end
    if marque then
        -- Les personnages à moins de 10 m. GET_CLOSEST_PED a des options dont on ne connaît pas le
        -- sens sur 1.0.2.1 (certaines écartent sans doute les personnages en animation, comme un
        -- employé derrière un comptoir) : on essaie toutes les combinaisons et on garde tout ce qui sort.
        local vus: { [string]: boolean } = {}
        local n = 0
        for combo = 0, 63 do
            local function b(bit: number): boolean
                return bit32.band(combo, bit) ~= 0
            end
            local sortie = buffer.create(16)
            local ok, trouve = appel("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
                x, y, z, 10.0, b(1), b(2), sortie, b(4), b(8), b(16), b(32))
            if ok and trouve == true then
                local autre = buffer.readstring(sortie, 0, 16)
                if autre ~= AUCUN and autre ~= ped and not vus[autre] then
                    vus[autre] = true
                    n += 1
                    local ax, ay, az = position(autre)
                    local okm, m = appel("ENTITY::GET_ENTITY_MODEL", "h->u64", autre)
                    log(string.format("REPERE personnage : pos %.2f %.2f %.2f cap %.1f à %.1f m modele %s (options %d)",
                        ax or 0, ay or 0, az or 0, cap(autre),
                        if ax ~= nil and ay ~= nil then distance2d(x, y, ax, ay) else -1,
                        if okm then tostring(m) else "?", combo))
                end
            end
        end
        if n == 0 then
            log("REPERE personnage : aucun à moins de 10 m, quelles que soient les options")
        end
    end
end

-- ---------------------------------------------------------------------------------------------
-- Boucle
-- ---------------------------------------------------------------------------------------------
local icones_ok = false
local icones_chrono = 5.0
local connus = 0
for _, l in LIEUX do
    if l.accueil ~= nil then
        connus += 1
        postes[l.nom] = { lieu = l, ped = nil, invite = nil }
    end
end
log(string.format("prêt : %d motels et hôtels, %d accueils connus%s", #LIEUX, connus,
    if REPERAGE then ", mode repérage" else ""))

local libelles_nettoyes = false
if type(vise.on_unload) == "function" then
    pcall(vise.on_unload, function()
        pcall(retirer_libelle)
        for _, poste in postes do
            pcall(retirer_invite, poste)
        end
        if atterrissage ~= nil then
            local ped = joueur()
            if ped ~= nil then
                appel(GELER, "h,b->", ped, false)
            end
        end
        pcall(Nuit.arreter_vol)
        pcall(Liste.rendre)
        pcall(GameUI.close_all)
        pcall(Textes.rendre)
        pcall(function() troupe:cleanup("delete") end)
        noir = 0
    end)
end

local verif = 0.0
local f7_avant = false
local nos_chrono = 0.0
local menu_de: Poste? = nil -- l'accueil dont le menu est ouvert, et où était le joueur
local menu_x, menu_y = 0.0, 0.0
vise.on_tick(function(dt: number)
    Liste.tick(dt)
    GameUI.update()
    troupe:tick(dt)
    chrono += dt

    if etape == "ciel" then
        local ou = Nuit.suivre_vol(dt)
        local ped = joueur()
        if ou == "rate" then
            log("la montée au ciel n'est pas partie : fondu au noir")
            etape, chrono = "endormissement", 0
        elseif ou == "haut" and ped ~= nil then
            dormir(ped) -- l'heure change pendant qu'on est là-haut
        elseif ou == "fini" then
            etape, chrono = "eveille", 0
            log("redescendu")
            if ped ~= nil then
                Nuit.reveil(ped, niveau_nuit, log)
            end
            sauvegarder()
        end
        return
    elseif etape == "endormissement" then
        noir = math.min(1, chrono / FONDU)
        if chrono >= FONDU then
            local ped = joueur()
            if ped ~= nil then
                dormir(ped)
                Nuit.reveil(ped, niveau_nuit, log)
            end
            sauvegarder()
            etape, chrono = "nuit", 0
        end
        return
    elseif etape == "nuit" then
        noir = 1
        if (chrono >= NOIR_MIN and not (sauvegarde_ok and sauvegarde_en_cours())) or chrono >= NOIR_MAX then
            etape, chrono = "reveil", 0
        end
        return
    elseif etape == "reveil" then
        noir = math.max(0, 1 - chrono / FONDU)
        if chrono >= FONDU then
            noir = 0
            etape, chrono = "eveille", 0
        end
        return
    end

    local ped = joueur()
    if ped == nil then
        return
    end
    Nuit.suivre_bonus(dt, ped, log)
    -- F7 : placer un réceptionniste ; et nos réceptionnistes près du joueur (toutes les secondes).
    local f7 = false
    if f7 and not f7_avant then
        placer_receptionniste(ped)
    end
    f7_avant = f7
    nos_chrono += dt
    if nos_chrono >= 1.0 and #NOS_RECEPTIONNISTES + #A_POSER > 0 then
        nos_chrono = 0
        local px, py, pz = position(ped)
        if px ~= nil and py ~= nil then
            if pz ~= nil and atterrissage == nil then
                poser_nouveaux(px, py, pz)
            end
            suivre_nos_receptionnistes(px, py)
        end
    end
    if icones_a_refaire then
        icones_a_refaire, icones_ok, icones_chrono = false, false, 5.0
    end
    if not icones_ok then
        icones_chrono += dt
        if icones_chrono >= 5.0 then
            icones_chrono = 0
            icones_ok = poser_icones()
        end
    end
    if atterrissage ~= nil and not REPERAGE then
        poser_au_sol(ped, dt)
        return
    end
    if REPERAGE then
        reperage(dt, ped)
    end

    if not libelles_nettoyes then
        -- Une version précédente a pu laisser des textes remplacés.
        for _, nom in NOMS_POSITIFS do
            appel("VISE::_CLEAR_TEXT_LABEL", "u32->b", vise.joaat(nom))
        end
        libelles_nettoyes = true
    end
    if not libelles_sondes then
        sonder_libelles()
        libelles_sondes = true
    end

    -- Appui sur l'invite « ONE ROOM » : à vérifier à chaque image.
    -- Elle ouvre le menu du jeu ; on ne paie qu'en choisissant une heure. Retour, ou s'éloigner : rien.
    if menu_de ~= nil then
        local a = menu_de.lieu.accueil :: Accueil
        local mx, my = position(ped)
        if not GameUI.is_menu_open() then
            menu_de = nil
        elseif not a_pied(ped) or mx == nil or my == nil or distance2d(mx, my, menu_x, menu_y) > 4 or a == nil then
            GameUI.close_menu()
            menu_de = nil
        end
        return
    end
    for _, poste in postes do
        if poste.invite ~= nil and Liste.pressee(poste.invite) and a_pied(ped) then
            local lignes = {}
            for _, v in REVEILS do
                table.insert(lignes, Textes.ligne(v.texte))
            end
            local ok, err = GameUI.menu(lignes, {
                on_select = function(i: number)
                    menu_de = nil
                    local choix, moi = REVEILS[i], joueur()
                    if choix ~= nil and moi ~= nil and a_pied(moi) and payer(moi, poste.lieu) then
                        reveil_voulu = choix.heure
                        retirer_invite(poste)
                        niveau_nuit = poste.lieu.niveau
                        etape, chrono = if Nuit.monter(moi) then "ciel" else "endormissement", 0
                    end
                end,
                on_cancel = function()
                    menu_de = nil
                end,
            })
            if ok then
                local mx, my = position(ped)
                menu_de, menu_x, menu_y = poste, mx or 0, my or 0
                retirer_invite(poste) -- le bouton sert au menu
                log("menu ouvert à " .. poste.lieu.nom)
            else
                log("menu refusé : " .. tostring(err))
            end
            return
        end
    end

    -- Présence des réceptionnistes : deux fois par seconde.
    verif += dt
    if not Liste.vise() then
        for _, poste in postes do
            if poste.invite ~= nil then
                retirer_invite(poste)
            end
        end
    end
    if verif < (if Liste.vise() then 0.15 else 0.5) and not Liste.bascule then
        return
    end
    verif = 0
    local px, py, pz = position(ped)
    if px == nil or py == nil or pz == nil then
        return
    end
    for _, poste in postes do
        local a = poste.lieu.accueil :: Accueil
        if distance2d(px, py, a.x, a.y) <= PROCHE then
            surveiller(poste, ped)
            maj_invite(poste, px, py)
        elseif poste.ped ~= nil or poste.invite ~= nil then
            liberer(poste)
        end
    end
end)
