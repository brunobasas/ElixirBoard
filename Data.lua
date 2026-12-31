-- Grupos de buffs según la tabla de Wowhead para WoW Forever ("Stat / Pick One / Notes").
-- Lo primero de cada fila sigue las listas por especialización de RankedBoost (kit y carry).
-- Solo consumibles de banda de nivel alto (regla de Bruno): nada de rangos menores.
-- Solo cuenta un buff por grupo. Un objeto que sale en dos grupos (Mongoose, Grizzly,
-- Phalanx, Wicked Regeneration) ocupa los dos y choca con lo que haya en cualquiera.
-- IDs de objeto: tools/wago/ItemSparse_forever.csv de Crafter's Journal (datos de Forever)
-- y los de siempre de Classic para Juju, Winterfall Firewater y Bogling Root.
-- `alt`: otros IDs que cuentan como el mismo objeto (variantes o rangos).
local _, EB = ...

EB.ITEM = {
    JUJU_POWER        = { id = 12451 },
    GREATER_STRENGTH  = { id = 9206 },
    -- (fila «2% crítico»: cada elixir solo para quien usa su atributo. Grizzly = Fuerza: no
    -- para pícaros ni cazadores; Mongoose = Agilidad: físicos; Whale: tanques; Owl/Sages: lanzadores)
    GRIZZLY           = { id = 250351, roles = { MELEE = true, TANK = true }, noClasses = { ROGUE = true, HUNTER = true }, best = { MELEE = true } },
    -- (`addTo`: en Mi panel se ofrece en esa fila, la de 2% crítico, y no en Agilidad)
    MONGOOSE          = { id = 13452, addTo = "CRIT", roles = { MELEE = true, RANGED = true, TANK = true }, best = { MELEE = true, RANGED = true } },
    GREATER_AGILITY   = { id = 9187 },
    CUNNING           = { id = 250328 },
    -- RankedBoost: Ferocity para pícaros y ferales, sustituye a Mongoose o Grizzly (va en Crítico,
    -- donde chocan los dos); Brute Force para tanques (Fuerza, choca con Grizzly)
    FEROCITY          = { id = 250350, roles = { MELEE = true }, classes = { ROGUE = true, DRUID = true } },
    BRUTE_FORCE       = { id = 13453, roles = { TANK = true, MELEE = true }, best = { TANK = true } },
    OWL               = { id = 250337, roles = { CASTER = true, HEALER = true }, best = { CASTER = true, HEALER = true } },
    SAGES             = { id = 250338, roles = { CASTER = true, HEALER = true }, best = { CASTER = true, HEALER = true } },
    WHALE             = { id = 250348, roles = { TANK = true }, best = { TANK = true } },
    JUJU_MIGHT        = { id = 12460 },
    WINTERFALL        = { id = 12820 },
    DISTILLED_FW      = { id = 246948, best = { MELEE = true } },
    GREATER_ARCANE    = { id = 13454 },
    ARCANE            = { id = 9155 },
    LESSER_ARCANE     = { id = 250342, alt = { 217398 } },
    MINOR_ARCANE      = { id = 247754 },
    GREATER_CLERIC    = { id = 250333 },
    -- `extra`: de rango menor, no sale nunca por sí solo; solo si alguien lo añade en Mi panel
    -- (a petición de usuarios de CurseForge, 2026-12-23)
    LESSER_CLERIC     = { id = 250331, extra = true },
    GREATER_INTELLECT = { id = 9179 },
    INTELLECT         = { id = 250354 },
    LESSER_INTELLECT  = { id = 250353 },
    GREATER_SPIRIT    = { id = 250347 },
    PHALANX           = { id = 250329 },
    GREATER_FORT      = { id = 250335 },
    FORTITUDE         = { id = 250334, extra = true },
    LESSER_FORT       = { id = 3825 },
    MINOR_FORT        = { id = 2458 },
    GREATER_DEFENSE   = { id = 13445 },
    GREATER_MAGEBLOOD = { id = 250341 },
    MAGEBLOOD         = { id = 20007, notYet = true },   -- (receta de los Zandalar: Zul'Gurub aún no está en Forever)
    LESSER_MAGEBLOOD  = { id = 250340 },
    MINOR_MAGEBLOOD   = { id = 250339 },
    WICKED_REGEN      = { id = 250336 },
    TROLLS_BLOOD      = { id = 20004, alt = { 3826 } },   -- Major (y Mighty)
    MINOR_FORCE       = { id = 247755 },
    BOGLING_ROOT      = { id = 5206 },
    GIFT_OF_ARTHAS    = { id = 9088 },   -- tabla de stackeo: «Enemy Damage Taken»

    -- Frascos (uno a la vez). `roles`/`classes`: solo salen para esos roles o clases.
    -- Orden en cada fila: de mejor a peor; `best`: va delante para esos roles.
    -- `alsoFor`: además para esa clase y rol (Supreme Power para el paladín reprensión).
    -- Los «Natural» son de Forever: por el nombre, para físicos (sin comprobar su efecto).
    FLASK_TITANS      = { id = 13510, roles = { TANK = true, MELEE = true, RANGED = true }, best = { TANK = true, MELEE = true, RANGED = true } },
    FLASK_SUPREME     = { id = 13512, roles = { CASTER = true }, alsoFor = { { class = "PALADIN", role = "MELEE" }, { class = "PALADIN", role = "TANK" } }, best = { CASTER = true } },
    FLASK_WISDOM      = { id = 13511, roles = { HEALER = true }, best = { HEALER = true } },
    -- «Natural» de Forever: +30 aguante y, en bandas, golpe / 2% crítico / pericia / 2% celeridad
    FLASK_N_ACCURACY  = { id = 274273, roles = { CASTER = true, RANGED = true } },
    FLASK_N_AGGRESSION= { id = 274274, roles = { HEALER = true, RANGED = true } },
    FLASK_N_PRECISION = { id = 274275, roles = { MELEE = true, TANK = true } },
    FLASK_N_SWIFTNESS = { id = 274276, roles = { HEALER = true, CASTER = true } },
    -- Situacionales para tanques
    FLASK_CHROMATIC   = { id = 13513, roles = { TANK = true }, boss = true },
    FLASK_PETRIFICATION = { id = 13506, roles = { TANK = true }, boss = true },

    -- Arma (mano derecha): aceites para hechizos, piedras para cuerpo a cuerpo
    -- `notYet`: aún no se puede fabricar en Forever (Bruno): sale en su fila, pero al final,
    -- nunca como recomendado y nunca en la lista de la compra
    BRILLIANT_WIZARD  = { id = 20749, roles = { CASTER = true }, notYet = true },
    WIZARD_OIL        = { id = 20750, roles = { CASTER = true }, alsoFor = { { class = "PALADIN", role = "TANK" } } },
    LESSER_WIZARD     = { id = 20746, roles = { CASTER = true } },
    BRILLIANT_MANA    = { id = 20748, roles = { HEALER = true }, alsoFor = { { class = "HUNTER", role = "RANGED" } } },
    LESSER_MANA_OIL   = { id = 20747, roles = { HEALER = true }, alsoFor = { { class = "HUNTER", role = "RANGED" } } },
    -- Shadow/Frost Oil escalan con el poder con hechizos: para paladín (ret/prot) y chamán mejora
    SHADOW_OIL        = { id = 3824, roles = { MELEE = true, TANK = true }, classes = { PALADIN = true, SHAMAN = true } },
    FROST_OIL         = { id = 3829, roles = { MELEE = true, TANK = true }, classes = { PALADIN = true, SHAMAN = true } },
    -- Piedras de herrería (también para el druida feral: en Forever escalan su daño).
    -- `edge`: afilar para filos (espadas, hachas, dagas, armas de asta), peso para
    -- romas (mazas, bastones); la Elemental vale para cualquiera.
    ELEMENTAL_STONE   = { id = 18262, roles = { MELEE = true, TANK = true }, best = { MELEE = true } },
    DENSE_SHARPENING  = { id = 12404, roles = { MELEE = true, TANK = true }, edge = "blade" },
    DENSE_WEIGHT      = { id = 12643, roles = { MELEE = true, TANK = true }, edge = "blunt" },
    SOLID_SHARPENING  = { id = 7964, roles = { MELEE = true, TANK = true }, edge = "blade" },
    SOLID_WEIGHT      = { id = 7965, roles = { MELEE = true, TANK = true }, edge = "blunt" },

    -- Venenos de pícaro (mano izquierda)
    -- (en cualquiera de las dos manos. `hand`: va primero en esa mano. Guías de Forever:
    -- Instant en la derecha y Deadly en la izquierda, que pega más rápido)
    INSTANT_POISON    = { id = 8928, alt = { 8927, 8926 }, classes = { ROGUE = true }, classLock = true, best = { MELEE = true }, hand = "main" },
    DEADLY_POISON     = { id = 20844, alt = { 8985, 8984 }, classes = { ROGUE = true }, classLock = true, best = { MELEE = true }, hand = "off" },
    WOUND_POISON      = { id = 10922, alt = { 10921 }, classes = { ROGUE = true }, classLock = true, best = { MELEE = true } },
    CRIPPLING_POISON  = { id = 3776, alt = { 3775 }, classes = { ROGUE = true }, classLock = true, best = { MELEE = true } },
    MINDNUMBING       = { id = 9186, alt = { 9185, 5237 }, classes = { ROGUE = true }, classLock = true, best = { MELEE = true } },

    -- Comida: la lista de Bruno para Forever (el buff se llama como el plato).
    -- Fuerza: guerrero, paladín, chamán. Agilidad (no estaba en su lista, de las guías):
    -- pícaro, cazador, druida.
    CLAM_LINGUINE     = { id = 250081, roles = { TANK = true } },          -- aguante
    TURTLE_STEW       = { id = 250068, roles = { TANK = true }, best = { TANK = true } },          -- aguante
    BEAR_BRUSCITTI    = { id = 250070, roles = { MELEE = true, TANK = true }, classes = { WARRIOR = true, PALADIN = true, SHAMAN = true } },
    STAG_STEAK        = { id = 250071, roles = { MELEE = true, TANK = true }, classes = { WARRIOR = true, PALADIN = true, SHAMAN = true } },
    DUMPLINGS         = { id = 20452, roles = { MELEE = true, TANK = true }, classes = { WARRIOR = true, PALADIN = true, SHAMAN = true }, best = { MELEE = true } },
    SWIFTSTRIKE_STEAK = { id = 250072, roles = { MELEE = true, RANGED = true, TANK = true }, classes = { ROGUE = true, HUNTER = true, DRUID = true } },
    FLANK_AU_POIVRE   = { id = 250069, roles = { MELEE = true, RANGED = true, TANK = true }, classes = { ROGUE = true, HUNTER = true, DRUID = true } },
    LOBSTER_STEW      = { id = 13933, roles = { CASTER = true }, alsoFor = { { class = "PALADIN", role = "TANK" }, { class = "PALADIN", role = "MELEE", group = "HOLYRET" } }, best = { CASTER = true } },       -- poder con hechizos
    BAKED_SALMON      = { id = 13935, roles = { CASTER = true }, alsoFor = { { class = "PALADIN", role = "TANK" }, { class = "PALADIN", role = "MELEE", group = "HOLYRET" } }, best = { CASTER = true } },       -- poder con hechizos
    SAGES_TEA         = { id = 249870, roles = { HEALER = true }, best = { HEALER = true } },      -- sanación
    SOARING_PAMPLONA  = { id = 250066, roles = { CASTER = true, HEALER = true } },                 -- intelecto
    BAT_HACHEE        = { id = 250067, roles = { CASTER = true, HEALER = true } },                 -- intelecto
    WICKED_SMOOTHIE   = { id = 249876, roles = { CASTER = true, HEALER = true } },                 -- espíritu

    -- Alcohol: uno a la vez; se suma a la comida, los elixires y los buffs de banda
    RUMSEY_RUM        = { id = 21151, best = { TANK = true } },                                 -- aguante
    KREEGS_STOUT      = { id = 18284, roles = { CASTER = true, HEALER = true } },               -- espíritu

    -- Explosivos: comparten 1 min de reutilización. `engineer`: solo con Ingeniería; los
    -- EZ-Thro y SAF-T los puede usar cualquiera.
    SAPPER_CHARGE       = { id = 10646, engineer = true },
    EZ_DARK_BOMB        = { id = 260817 },
    DARK_IRON_BOMB      = { id = 16005, engineer = true },
    THORIUM_GRENADE     = { id = 15993, engineer = true },
    EZ_THORIUM_GRENADE  = { id = 260816 },
    DENSE_DYNAMITE      = { id = 18641, engineer = true },
    SAFT_DYNAMITE       = { id = 260814 },
    ARCANE_BOMB         = { id = 16040, engineer = true },
    EZ_MANA_BOMB        = { id = 260818 },
    EZ_DYNAMITE_II      = { id = 18588 },
    HOLY_WATER          = { id = 13180 },   -- (solo no-muertos; en la misma lista de la guía)

    -- Tierras Devastadas: +25 a un atributo, 1 h, solo una a la vez y solo puedes llevar una
    -- de cada; se suman a todo. Fila opcional (escondida por defecto, se activa en Opciones > Filas)
    ROIDS             = { id = 8410, roles = { MELEE = true, TANK = true }, classes = { WARRIOR = true, PALADIN = true, SHAMAN = true } },
    SCORPOK           = { id = 8412, roles = { MELEE = true, RANGED = true, TANK = true }, classes = { ROGUE = true, HUNTER = true, DRUID = true } },
    LUNG_JUICE        = { id = 8411, roles = { TANK = true } },
    CEREBRAL_CORTEX   = { id = 8423, roles = { CASTER = true, HEALER = true } },
    GIZZARD_GUM       = { id = 8424, roles = { CASTER = true, HEALER = true } },

    -- Dragonbreath Chili: se suma a cualquier comida (fila opcional)
    DRAGONBREATH_CHILI = { id = 12217, roles = { MELEE = true, TANK = true } },
    -- Té de cardo (pícaro): comparte reutilización con piedras, runas y gemas
    THISTLE_TEA       = { id = 7676, classes = { ROGUE = true }, classLock = true },

    -- Zanza (uno a la vez). (Las de Tierras Devastadas no: +25 a un atributo, de una
    -- misión, solo puedes llevar una de cada y se pierde al morir: no compensa en banda)
    SPIRIT_ZANZA      = { id = 20079 },
    SWIFTNESS_ZANZA   = { id = 20081 },
    SHEEN_ZANZA       = { id = 20080 },

    -- Pociones: todas comparten 2 min de reutilización, así que van en una sola fila,
    -- de mejor a peor según el rol (tabla de Wowhead Forever que pasó Bruno)
    MAJOR_SPELLBLAST  = { id = 250937, roles = { CASTER = true }, best = { CASTER = true } },
    MAJOR_FRENZY      = { id = 250943, alt = { 250940 }, roles = { MELEE = true, RANGED = true }, best = { MELEE = true, RANGED = true } },
    MIGHTY_RAGE       = { id = 13442, roles = { MELEE = true, TANK = true }, classes = { WARRIOR = true, DRUID = true, PALADIN = true, SHAMAN = true },
                          notFor = { { class = "DRUID", role = "MELEE" } } },   -- (gato: RankedBoost solo lleva Major Frenzy)   -- en Forever da +60 fuerza a todos
    GREAT_RAGE        = { id = 5633, roles = { MELEE = true, TANK = true }, classes = { WARRIOR = true, DRUID = true } },
    STONESHIELD       = { id = 13455, roles = { TANK = true }, best = { TANK = true } },
    -- `mana`: solo para quien usa maná (no guerrero, pícaro ni druida en oso o gato)
    MAJOR_MANA        = { id = 13444, mana = true },
    MAJOR_HEALING     = { id = 13446 },
    MAJOR_DISC_HEAL   = { id = 241650 },
    MAJOR_MENDERS     = { id = 250949, roles = { HEALER = true }, best = { HEALER = true } },
    MAJOR_REJUV       = { id = 18253, roles = { CASTER = true, HEALER = true } },   -- vida y maná
    -- No comparten la de las pociones: piedra de salud, runas y gema de maná
    MAJOR_HEALTHSTONE = { id = 9421, alt = { 19012, 19013 }, noAH = true },   -- (`noAH`: no se vende en la subasta)
    GREATER_HEALTHSTONE = { id = 5510, alt = { 19010, 19011 } },
    DEMONIC_RUNE      = { id = 12662, mana = true, best = { CASTER = true } },
    DARK_RUNE         = { id = 20520, mana = true, best = { HEALER = true } },
    MANA_RUBY         = { id = 8008, alt = { 8007 }, classes = { MAGE = true }, noAH = true, classLock = true },

    -- Para jefes concretos (`boss`: se esconden en las opciones). Son pociones: van en la fila de pociones
    GREATER_FIRE_PROT   = { id = 13457, boss = true },
    GREATER_FROST_PROT  = { id = 13456, boss = true },
    GREATER_NATURE_PROT = { id = 13458, boss = true },
    GREATER_SHADOW_PROT = { id = 13459, boss = true },
    GREATER_ARCANE_PROT = { id = 13461, boss = true },
    MAGIC_RES_POTION    = { id = 9036, boss = true, roles = { TANK = true } },   -- RankedBoost: tanques
    GREATER_HOLY_PROT   = { id = 13460, boss = true },
    LIMITED_INVULN      = { id = 3387, boss = true },
    FREE_ACTION         = { id = 5634, boss = true },
    LIVING_ACTION       = { id = 20008, boss = true },
    SWIFTNESS           = { id = 2459, boss = true },
    CAUSTIC_SMOG        = { id = 250951, boss = true },
    VENOMOUS_BLOOD      = { id = 250950, boss = true },
    DRAGONFIRE          = { id = 250953, boss = true },
    DEMON_SLAYING       = { id = 9224, boss = true },
    BEAST_SLAYING       = { id = 250955, boss = true },
    ELEMENTAL_PURGING   = { id = 250954, boss = true, roles = { CASTER = true } },   -- +105 daño con hechizos contra elementales

    -- Poder de una escuela (se suma a Greater Arcane)
    -- `rowLabel`: la fila se llama como la escuela de su primer elixir («Shadow Power»...)
    SHADOW_POWER        = { id = 9264, schools = { SHADOW = true }, rowLabel = "SHADOWPOWER" },
    FROST_POWER         = { id = 17708, schools = { FROST = true }, rowLabel = "FROSTPOWER" },
    -- (21546 era el Greater Firepower de Classic; en Forever es «Elixir of Holy Power»:
    -- +40 daño Sagrado, según su ficha de Wowhead Forever)
    HOLY_POWER          = { id = 21546, schools = { HOLY = true }, rowLabel = "HOLYPOWER" },
    FIRE_POWER          = { id = 6373, schools = { FIRE = true }, rowLabel = "FIREPOWER" },
    NATURE_POWER        = { id = 250343, schools = { NATURE = true }, rowLabel = "NATUREPOWER" },

    -- Pergaminos de mago (Comprensión, habilidad de Forever solo de mago): caen de cualquier
    -- bicho, el mago los descifra y cualquier mago los usa; 1 h. Los imbuir van en un bastón
    -- (`staff`). IDs de Wowhead Forever. Sin comprobar si chocan con el aceite del arma.
    IMBUE_GREATER_FLAME = { id = 277500, classes = { MAGE = true }, classLock = true, staff = true, schools = { FIRE = true } },
    IMBUE_GREATER_FROST = { id = 277501, classes = { MAGE = true }, classLock = true, staff = true, schools = { FROST = true } },
    IMBUE_PRECISION     = { id = 277502, classes = { MAGE = true }, classLock = true, staff = true },   -- +1% crítico
    IMBUE_ACCURACY      = { id = 277494, classes = { MAGE = true }, classLock = true, staff = true },   -- +0,5% golpe
    CAT_FAMILIAR        = { id = 277493, classes = { MAGE = true }, classLock = true, extra = true },   -- +12 Intelecto
}

local I = EB.ITEM

-- Encantamientos temporales de clase (no son consumibles): ID de encantamiento del arma
-- (GetWeaponEnchantInfo) → hechizo para el icono. Con uno puesto, la fila del arma sale
-- con ✓ y su icono, no con el de un aceite. IDs de warcraft.wiki.gg (EnchantId).
local FIRESTONE, ROCKBITER, FLAMETONGUE, FROSTBRAND, WINDFURY = 17953, 8017, 8024, 8033, 8232
EB.CLASS_IMBUES = {
    [1803] = FIRESTONE, [1823] = FIRESTONE, [1824] = FIRESTONE, [1825] = FIRESTONE, [2645] = FIRESTONE,
    [29] = ROCKBITER, [6] = ROCKBITER, [1] = ROCKBITER, [503] = ROCKBITER, [1663] = ROCKBITER,
    [683] = ROCKBITER, [1664] = ROCKBITER, [2632] = ROCKBITER, [2633] = ROCKBITER,
    [5] = FLAMETONGUE, [4] = FLAMETONGUE, [3] = FLAMETONGUE, [523] = FLAMETONGUE, [1665] = FLAMETONGUE,
    [1666] = FLAMETONGUE, [2634] = FLAMETONGUE,
    [2] = FROSTBRAND, [12] = FROSTBRAND, [524] = FROSTBRAND, [1667] = FROSTBRAND, [1668] = FROSTBRAND,
    [2635] = FROSTBRAND,
    [283] = WINDFURY, [284] = WINDFURY, [525] = WINDFURY, [1669] = WINDFURY, [2636] = WINDFURY,
}
-- Orden de las filas = orden de la tabla. `ext`: buffs de clase que ocupan el grupo.
-- `classBuff`: con ese buff puesto, la fila sale con ✓ y el icono del hechizo.
EB.GROUPS = {
    { key = "STRENGTH",    items = { I.JUJU_POWER, I.GREATER_STRENGTH, I.GRIZZLY, I.BRUTE_FORCE }, note = true },
    -- (tanques: fila opcional, desactivada por defecto; Opciones > Filas)
    { key = "AGILITY",     optInFor = { TANK = true }, items = { I.MONGOOSE, I.GREATER_AGILITY, I.CUNNING },
      -- Pícaro, cazador y druida: una sola fila «Agilidad + 2% crítico» (el Mongoose ocupa las dos)
      merge = { key = "CRIT", label = "AGICRIT", classes = { ROGUE = true, HUNTER = true, DRUID = true } } },
    { key = "CRIT",        items = { I.MONGOOSE, I.GRIZZLY, I.FEROCITY, I.OWL, I.SAGES, I.WHALE }, note = true },
    -- (melee: en el panel de banda solo informa; RankedBoost no la pone entre las imprescindibles)
    { key = "ATTACKPOWER", raidOptionalFor = { MELEE = true }, items = { I.JUJU_MIGHT, I.WINTERFALL, I.DISTILLED_FW } },
    -- Paladín Reprensión: daño Sagrado (no está en la lista de RankedBoost; a petición de un
    -- usuario). Opcional: apagada hasta activarla en Opciones > Filas
    -- (`dev = true` en una fila: solo sale en la copia de desarrollo, EB.devBuild)
    { key = "HOLYRET",     classes = { PALADIN = true }, optInFor = { MELEE = true }, noKit = true,
      items = { I.HOLY_POWER, I.LOBSTER_STEW, I.BAKED_SALMON } },
    { key = "SPELLPOWER",  raidOptionalFor = { TANK = true }, items = { I.GREATER_ARCANE } },
    { key = "HEALING",     items = { I.GREATER_CLERIC, I.LESSER_CLERIC }, note = true },
    { key = "INTELLECT",   items = { I.GREATER_INTELLECT, I.CAT_FAMILIAR }, note = true, classBuff = true,
      ext = { 1459, 1460, 1461, 10156, 10157, 23028 } },          -- Intelecto Arcano, Luminosidad Arcana
    { key = "SPIRIT",      items = { I.GREATER_SPIRIT }, note = true, classBuff = true,
      ext = { 14752, 14818, 14819, 27841, 27681 } },              -- Espíritu Divino, Rezo de Espíritu
    { key = "MAXHEALTH",   optIn = true, items = { I.PHALANX, I.GREATER_FORT, I.FORTITUDE }, note = true,
      classBuff = true, ext = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 } },   -- Palabra de poder/Rezo de entereza
    { key = "ARMOR",       items = { I.PHALANX, I.GREATER_DEFENSE }, note = true },
    { key = "MANAREGEN",   raidOptionalFor = { CASTER = true }, optInFor = { RANGED = true }, items = { I.GREATER_MAGEBLOOD, I.MAGEBLOOD, I.WICKED_REGEN }, note = true },
    { key = "HEALTHREGEN", items = { I.TROLLS_BLOOD, I.WICKED_REGEN } },
    { key = "ARTHAS",      optIn = true, items = { I.GIFT_OF_ARTHAS }, noKit = true },   -- (de la tabla de Bruno, no de RankedBoost)
    -- (Sin fila de daño físico: solo había Minor Force y Bogling Root, nada de nivel de banda)
    -- `stacks`: los de la fila se suman entre sí (Icy Veins Forever: el brujo destrucción lleva
    -- Shadow Power y Fire Power a la vez). La fila está completa solo con todos los que salen.
    { key = "SCHOOLPOWER", stacks = true, raidOptionalFor = { TANK = true }, items = { I.SHADOW_POWER, I.NATURE_POWER, I.HOLY_POWER, I.FIRE_POWER, I.FROST_POWER }, note = true },
    -- Pergaminos de mago: opcional, apagada por defecto (Mi panel o Extras en el panel de banda)
    { key = "MAGESCROLL",  optIn = true, classes = { MAGE = true }, noKit = true, note = true,
      items = { I.IMBUE_GREATER_FLAME, I.IMBUE_GREATER_FROST, I.IMBUE_PRECISION, I.IMBUE_ACCURACY } },
    { key = "FLASK",       items = { I.FLASK_TITANS, I.FLASK_SUPREME, I.FLASK_WISDOM, I.FLASK_N_ACCURACY,
                                     I.FLASK_N_AGGRESSION, I.FLASK_N_PRECISION, I.FLASK_N_SWIFTNESS,
                                     I.FLASK_CHROMATIC, I.FLASK_PETRIFICATION } },
    -- `weapon`: no es un aura, es un encantamiento temporal del arma (GetWeaponEnchantInfo).
    -- Una fila por mano: la de la izquierda (clave POISON, de cuando solo era del pícaro) solo
    -- sale si llevas un arma en la izquierda. Los aceites no van en la izquierda.
    -- Las dos manos son huecos distintos: un objeto puede salir en las dos (excepción a la regla).
    { key = "WEAPON",      weapon = "main", note = true, optInFor = { RANGED = true },   -- (cazador: aceite de maná, opcional)
      items = { I.BRILLIANT_WIZARD, I.WIZARD_OIL, I.BRILLIANT_MANA, I.LESSER_MANA_OIL,
                I.SHADOW_OIL, I.FROST_OIL, I.ELEMENTAL_STONE, I.DENSE_SHARPENING, I.DENSE_WEIGHT,
                I.INSTANT_POISON, I.DEADLY_POISON, I.WOUND_POISON, I.CRIPPLING_POISON, I.MINDNUMBING } },
    { key = "POISON",      weapon = "off", label = "OFFHAND", needsOffHand = true, note = true,
      items = { I.INSTANT_POISON, I.DEADLY_POISON, I.WOUND_POISON, I.CRIPPLING_POISON, I.MINDNUMBING,
                I.ELEMENTAL_STONE, I.DENSE_SHARPENING, I.DENSE_WEIGHT } },
    -- La comida da «Bien alimentado» (u otro nombre), no el hechizo del objeto: se mira por los buffs
    { key = "FOOD",        food = true,
      items = { I.CLAM_LINGUINE, I.TURTLE_STEW, I.BEAR_BRUSCITTI, I.STAG_STEAK, I.DUMPLINGS, I.SWIFTSTRIKE_STEAK,
                I.FLANK_AU_POIVRE, I.LOBSTER_STEW, I.BAKED_SALMON, I.SAGES_TEA, I.SOARING_PAMPLONA, I.BAT_HACHEE,
                I.WICKED_SMOOTHIE },
      ext = { 19705, 19706, 19708, 19709, 19710, 19711, 24799, 18192, 18194, 22730, 25661, 18141, 18125 } },
    -- (`food`: el buff se busca también por el nombre del objeto)
    { key = "ALCOHOL",     optIn = true, food = true, note = true, items = { I.KREEGS_STOUT, I.RUMSEY_RUM } },
    { key = "CHILI",       optIn = true, food = true, note = true, items = { I.DRAGONBREATH_CHILI } },
    { key = "BLASTED",     optIn = true, note = true,
      items = { I.ROIDS, I.SCORPOK, I.LUNG_JUICE, I.CEREBRAL_CORTEX, I.GIZZARD_GUM } },
    -- Zanza: de Zul'Gurub, que aún no está en Forever: escondida hasta activarla en Opciones > Filas
    { key = "ZANZA",       optIn = true, items = { I.SPIRIT_ZANZA, I.SWIFTNESS_ZANZA, I.SHEEN_ZANZA } },
    -- `stock`: no es un buff; la fila está bien si llevas alguna (sin choques entre ellas)
    -- Una fila por reutilización compartida (Wowhead Forever): todas las pociones van
    -- juntas (2 min); piedras de salud, runas y gemas de maná comparten otra (2 min).
    -- `boss` en un objeto: situacional, solo sale con la opción «Consumibles situacionales».
    { key = "POTION",      stock = true, note = true,
      items = { I.MAJOR_SPELLBLAST, I.MAJOR_FRENZY, I.MIGHTY_RAGE, I.STONESHIELD, I.MAJOR_MANA,
                I.MAJOR_REJUV, I.MAJOR_HEALING, I.MAJOR_DISC_HEAL, I.MAJOR_MENDERS,
                I.GREATER_FIRE_PROT, I.GREATER_FROST_PROT, I.GREATER_NATURE_PROT, I.GREATER_SHADOW_PROT,
                I.GREATER_ARCANE_PROT, I.GREATER_HOLY_PROT, I.MAGIC_RES_POTION, I.LIMITED_INVULN, I.FREE_ACTION, I.LIVING_ACTION,
                I.SWIFTNESS, I.CAUSTIC_SMOG, I.VENOMOUS_BLOOD, I.DRAGONFIRE, I.DEMON_SLAYING, I.BEAST_SLAYING,
                I.ELEMENTAL_PURGING } },
    { key = "EXPLOSIVE",   optIn = true, stock = true, note = true,
      items = { I.SAPPER_CHARGE, I.EZ_DARK_BOMB, I.DARK_IRON_BOMB, I.THORIUM_GRENADE, I.EZ_THORIUM_GRENADE,
                I.DENSE_DYNAMITE, I.SAFT_DYNAMITE, I.ARCANE_BOMB, I.EZ_MANA_BOMB, I.EZ_DYNAMITE_II, I.HOLY_WATER } },
    { key = "STONES",      stock = true, note = true,
      items = { I.MAJOR_HEALTHSTONE, I.THISTLE_TEA, I.MANA_RUBY, I.DEMONIC_RUNE, I.DARK_RUNE } },
}

-- Lista de RankedBoost por clase y rol (kit de banda y «Carry»), en su orden.
-- Lo de la lista va primero en su fila, y una fila de rol (no las comunes: frasco, arma,
-- comida, pociones...) sin nada de la lista no sale. `noKit` en una fila: sale igual.
local STR_MELEE = { I.FLASK_TITANS, I.GRIZZLY, I.DISTILLED_FW, I.DUMPLINGS, I.ELEMENTAL_STONE,
                    I.MAJOR_FRENZY, I.MIGHTY_RAGE }
-- (Mongoose: no está en la lista de RankedBoost, pero sí en la tabla de tanque de Wowhead
-- Forever; a petición de los usuarios, fila de Agilidad para todos los tanques)
local TANK_KIT  = { I.FLASK_TITANS, I.PHALANX, I.TROLLS_BLOOD, I.BRUTE_FORCE, I.MONGOOSE, I.TURTLE_STEW,
                    I.STONESHIELD, I.GREATER_FIRE_PROT }
-- Paladín protección: amenaza con daño Sagrado, así que además Greater Arcane (fila de poder
-- con hechizos). La comida de aguante sigue primero; la de poder con hechizos sale detrás.
local PROT_PALADIN_KIT = { I.FLASK_TITANS, I.PHALANX, I.MONGOOSE, I.GREATER_ARCANE, I.HOLY_POWER, I.TROLLS_BLOOD, I.BRUTE_FORCE,
                           I.TURTLE_STEW, I.STONESHIELD, I.GREATER_FIRE_PROT }
local HEAL_KIT  = { I.FLASK_WISDOM, I.GREATER_CLERIC, I.GREATER_MAGEBLOOD, I.OWL, I.SAGES_TEA,
                    I.BRILLIANT_MANA, I.MAJOR_MENDERS, I.MAJOR_MANA, I.DARK_RUNE }
-- Lanzador: el de mago arcano; cada uno añade su elixir de escuela (sale según el árbol)
local function CasterKit(...)
    local kit = { I.FLASK_SUPREME, I.GREATER_ARCANE }
    for _, item in ipairs({ ... }) do kit[#kit + 1] = item end
    -- (Greater Mageblood: no está en la lista de RankedBoost; Bruno lo quiere para todos los
    -- lanzadores, pero en el panel de banda no cuenta como obligatorio: `raidOptionalFor`)
    for _, item in ipairs({ I.OWL, I.GREATER_MAGEBLOOD, I.LOBSTER_STEW, I.BRILLIANT_WIZARD, I.MAJOR_SPELLBLAST,
                            I.DEMONIC_RUNE, I.MAJOR_MANA }) do kit[#kit + 1] = item end
    return kit
end
EB.KITS = {
    WARRIOR = { MELEE = STR_MELEE, TANK = TANK_KIT },
    PALADIN = { MELEE = STR_MELEE, TANK = PROT_PALADIN_KIT, HEALER = HEAL_KIT },
    SHAMAN  = { MELEE = STR_MELEE, CASTER = CasterKit(I.NATURE_POWER), HEALER = HEAL_KIT },
    ROGUE   = { MELEE = { I.FLASK_TITANS, I.MONGOOSE, I.DISTILLED_FW, I.SWIFTSTRIKE_STEAK,
                          I.ELEMENTAL_STONE, I.MAJOR_FRENZY } },
    -- (cazador: Mageblood y aceite de maná a petición de los usuarios; filas opcionales, `optInFor`)
    HUNTER  = { RANGED = { I.FLASK_TITANS, I.MONGOOSE, I.SWIFTSTRIKE_STEAK, I.MAJOR_FRENZY, I.MAJOR_MANA,
                           I.GREATER_MAGEBLOOD, I.BRILLIANT_MANA } },
    PRIEST  = { HEALER = HEAL_KIT, CASTER = CasterKit(I.SHADOW_POWER) },
    MAGE    = { CASTER = CasterKit(I.FIRE_POWER, I.FROST_POWER) },
    WARLOCK = { CASTER = CasterKit(I.SHADOW_POWER) },
    DRUID   = { CASTER = CasterKit(I.NATURE_POWER), HEALER = HEAL_KIT, TANK = TANK_KIT,
                MELEE = { I.FLASK_TITANS, I.GRIZZLY, I.DISTILLED_FW, I.SWIFTSTRIKE_STEAK,
                          I.ELEMENTAL_STONE, I.MAJOR_FRENZY } },
}

-- Filas que ve cada rol. Además, todos ven las de COMMON_GROUPS (dentro de cada fila
-- solo salen los objetos de su rol y clase; una fila sin ninguno no sale).
EB.ROLE_GROUPS = {
    TANK   = { MAXHEALTH = true, ARMOR = true, SPELLPOWER = true, SCHOOLPOWER = true, STRENGTH = true, AGILITY = true, ATTACKPOWER = true, HEALTHREGEN = true, ARTHAS = true },
    MELEE  = { STRENGTH = true, AGILITY = true, CRIT = true, ATTACKPOWER = true, HOLYRET = true },
    RANGED = { AGILITY = true, CRIT = true, ATTACKPOWER = true, INTELLECT = true, MANAREGEN = true },
    CASTER = { SPELLPOWER = true, SCHOOLPOWER = true, CRIT = true, INTELLECT = true, SPIRIT = true, MANAREGEN = true },
    HEALER = { HEALING = true, SCHOOLPOWER = true, INTELLECT = true, SPIRIT = true, MANAREGEN = true, CRIT = true },
}
EB.COMMON_GROUPS = { MAGESCROLL = true, POISON = true, CHILI = true, BLASTED = true, ALCOHOL = true, POTION = true, EXPLOSIVE = true, STONES = true, FLASK = true, WEAPON = true, FOOD = true, ZANZA = true, }
for _, set in pairs(EB.ROLE_GROUPS) do
    for k in pairs(EB.COMMON_GROUPS) do set[k] = true end
end
EB.ROLES = { "TANK", "MELEE", "RANGED", "CASTER", "HEALER" }
-- Roles que se pueden elegir en Opciones además de los de sus árboles (el druida feral tanquea)
EB.CLASS_EXTRA_ROLES = { DRUID = { "TANK" } }

-- Rol por clase y árbol de talentos (1, 2, 3 en el orden del juego).
EB.CLASS_TREES = {
    WARRIOR = { "MELEE", "MELEE", "TANK" },
    PALADIN = { "HEALER", "TANK", "MELEE" },
    HUNTER  = { "RANGED", "RANGED", "RANGED" },
    ROGUE   = { "MELEE", "MELEE", "MELEE" },
    PRIEST  = { "HEALER", "HEALER", "CASTER" },
    SHAMAN  = { "CASTER", "MELEE", "HEALER" },
    MAGE    = { "CASTER", "CASTER", "CASTER" },
    WARLOCK = { "CASTER", "CASTER", "CASTER" },
    DRUID   = { "CASTER", "MELEE", "HEALER" },
}

-- Icono de cada especialización (en el orden de EB.CLASS_TREES; los nombres en Locale.lua,
-- SPEC_<CLASE><n>). La API del juego no da nombres ni iconos fiables en Forever.
EB.SPEC_ICONS = {
    WARRIOR = { "Ability_Rogue_Eviscerate", "Ability_Warrior_InnerRage", "INV_Shield_06" },
    PALADIN = { "Spell_Holy_HolyBolt", "Spell_Holy_DevotionAura", "Spell_Holy_AuraOfLight" },
    HUNTER  = { "Ability_Hunter_BeastTaming", "Ability_Marksmanship", "Ability_Hunter_SwiftStrike" },
    ROGUE   = { "Ability_Rogue_Eviscerate", "Ability_BackStab", "Ability_Stealth" },
    PRIEST  = { "Spell_Holy_PowerWordShield", "Spell_Holy_GuardianSpirit", "Spell_Shadow_ShadowWordPain" },
    SHAMAN  = { "Spell_Nature_Lightning", "Spell_Nature_LightningShield", "Spell_Nature_MagicImmunity" },
    MAGE    = { "Spell_Holy_MagicalSentry", "Spell_Fire_FireBolt02", "Spell_Frost_FrostBolt02" },
    WARLOCK = { "Spell_Shadow_DeathCoil", "Spell_Shadow_Metamorphosis", "Spell_Shadow_RainOfFire" },
    DRUID   = { "Spell_Nature_StarFall", "Ability_Druid_CatForm", "Spell_Nature_HealingTouch" },
}
-- Roles extra (druida oso): su icono
EB.EXTRA_ICONS = { DRUID = { TANK = "Ability_Racial_BearForm" } }

-- Escuelas de cada especialización: deciden qué elixires de poder de escuela salen
-- (un objeto con `schools` solo sale si la especialización tiene alguna de ellas).
EB.CLASS_SCHOOLS = {
    PALADIN = { { HOLY = true }, { HOLY = true }, { HOLY = true } },   -- (Reprensión: solo para la fila HOLYRET)
    PRIEST  = { {}, { HOLY = true }, { SHADOW = true } },
    SHAMAN  = { { NATURE = true }, {}, {} },   -- (RankedBoost: Nature Power)
    MAGE    = { { ARCANE = true }, { FIRE = true }, { FROST = true } },
    WARLOCK = { { SHADOW = true }, { SHADOW = true }, { SHADOW = true } },   -- (RankedBoost: Shadow Power en las tres)
    DRUID   = { { NATURE = true, ARCANE = true }, {}, {} },
}

-- Cada objeto sabe en qué grupos está (y si es comida: su buff se busca por su nombre).
for _, g in ipairs(EB.GROUPS) do
    for _, item in ipairs(g.items) do
        if g.food then item.food = true end
        item.groups = item.groups or {}
        item.groups[#item.groups + 1] = g.key
    end
end
