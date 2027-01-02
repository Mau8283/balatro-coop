
----------------------------------------------------------------------------
-- Balatro Coop, based on Balatro Duo by dobrodeetel: 2-4 players (windows on one PC and/or over the network), each with
-- their own run, one shared blind score.
-- Appended to main.lua by Lovely. Everything lives in the DUO table.
-- Host decides blinds (select, skip, boss). Each player has own deck,
-- money, jokers and shop. Hand scores go into one shared pot per blind.
----------------------------------------------------------------------------
DUO = DUO or {}
local D = DUO
D.VERSION = '1.0'
D.MAX_PLAYERS = 4
D.PORT = 22123
D.DIFFS = {1, 1.5, 2, 2.5, 3}

local socket_ok, socket = pcall(require, 'socket')

--------------------------------------------------------------------- args
local function arg_index(name)
  for i, v in ipairs(arg or {}) do if v == name then return i end end
end
local function arg_value(name)
  local i = arg_index(name)
  return i and arg[i + 1] or nil
end
D.args = {
  guest = arg_index('--duo-guest') ~= nil,
  host = arg_index('--duo-host') ~= nil,
  bot = arg_index('--duo-bot') ~= nil,
  two_windows = arg_index('--duo-two-windows') ~= nil,
  deck_mode = arg_value('--duo-deck'),
  bot_deck = arg_value('--duo-bot-deck'),
  bot_stake = tonumber(arg_value('--duo-bot-stake') or ''),
  test_lag = tonumber(arg_value('--duo-test-lag') or ''),
  window = arg_value('--duo-window'),
  identity = arg_value('--duo-identity'),
  -- local window number (2..4) of a guest window opened by "Play together"
  slot = tonumber(arg_value('--duo-slot') or ''),
  address = arg_value('--duo-address'),
  -- start as a player joining over the network (own save folder, any gamepad)
  join = arg_value('--duo-join'),
  bind = arg_value('--duo-bind'),
  windows = tonumber(arg_value('--duo-windows') or ''),
  seed = arg_value('--duo-seed'),
  speed = tonumber(arg_value('--duo-speed') or ''),
  quit_ante = tonumber(arg_value('--duo-quit-ante') or ''),
  diff = tonumber(arg_value('--duo-diff') or ''),
  layout = arg_value('--duo-layout'),
  levels = arg_value('--duo-levels'),
  test_shop_lag = tonumber(arg_value('--duo-test-shop-lag') or ''),
  test_planets = arg_index('--duo-test-planets') ~= nil,
  test_host_shop_lag = tonumber(arg_value('--duo-test-host-shop-lag') or ''),
  test_secret = arg_index('--duo-test-secret') ~= nil,
  test_tags = arg_index('--duo-test-tags') ~= nil,
  test_old_nbc = arg_index('--duo-test-old-nbc') ~= nil,
  test_wish = arg_index('--duo-test-wish') ~= nil,
  test_slow = tonumber(arg_value('--duo-test-slow') or ''),
  test_continue = arg_index('--duo-test-continue') ~= nil,
  test_lang = arg_value('--duo-test-lang'),
  test_smodsui = arg_index('--duo-test-smodsui') ~= nil,
  test_pack_lag = tonumber(arg_value('--duo-test-pack-lag') or ''),
  test_reroll = arg_index('--duo-test-reroll') ~= nil,
  test_pause = tonumber(arg_value('--duo-test-pause') or ''),
  test_ante = arg_index('--duo-test-ante') ~= nil,
  test_old_ease = arg_index('--duo-test-old-ease') ~= nil,
  profile = arg_index('--duo-profile') ~= nil,
  -- memory census when Lua memory passes this many MB (default 200)
  census_mb = tonumber(arg_value('--duo-census-mb') or ''),
  test_jokers = tonumber(arg_value('--duo-test-jokers') or ''),
  test_pad = tonumber(arg_value('--duo-test-pad') or ''),
  test_newrun = arg_index('--duo-test-newrun') ~= nil,
  test_orbital = arg_index('--duo-test-orbital') ~= nil,
  test_old_tag = arg_index('--duo-test-old-tag') ~= nil,
  test_burnt = arg_index('--duo-test-burnt') ~= nil,
  tags = arg_value('--duo-tags'),
  give = arg_value('--duo-give'),
  bank = arg_value('--duo-bank'),
  test_bank = arg_index('--duo-test-bank') ~= nil,
  test_give = arg_index('--duo-test-give') ~= nil,
  test_view = arg_index('--duo-test-view') ~= nil,
  mod_dir = arg_value('--mod-dir'),
}

-- Lovely opens a log console next to the game. Players don't need it:
-- hide it unless started with --duo-console.
if not arg_index('--duo-console') then
  pcall(function()
    local ffi = require('ffi')
    pcall(ffi.cdef, 'void* GetConsoleWindow(void); int ShowWindow(void* hwnd, int cmd);')
    local hwnd = ffi.C.GetConsoleWindow()
    if hwnd ~= nil then ffi.load('user32').ShowWindow(hwnd, 0) end
  end)
end

------------------------------------------------------------------ strings
local STR = {
  ru = {
    mod_desc_1 = "Кооператив на 2-4 игрока: окна на одном ПК и/или по сети.", mod_desc_2 = "У каждого свой забег, очки блайнда общие.", mod_desc_3 = "Настройки: кнопка %s в главном меню.", mod_open = "Открыть меню %s",
    menu_button = 'КООП',
    title = 'Кооп (2-4 игрока)',
    two_windows = 'Играть вдвоём (2 окна)',
    play_windows = 'Играть вместе (%d окна)',
    windows = 'Окон на этом ПК',
    net = 'Игроки с других ПК',
    net_off = 'нет',
    net_on = 'да',
    host_only = 'Хост: только игроки по сети',
    join = 'Подключиться по адресу',
    join_title = 'Адрес хоста',
    join_hint = 'IP хоста в Radmin VPN / ZeroTier / локальной сети',
    join_go = 'Подключиться',
    paste = 'Вставить из буфера',
    my_addr = 'Адрес для друзей: %s',
    no_addr = 'Адрес этого ПК не найден',
    players = 'Игроки: %s',
    you = 'вы',
    partner = 'Напарник',
    player_n = 'Игрок %d',
    peer_left = '%s отключился',
    peer_joined = '%s подключился',
    peer_new_n = '%s начал новый забег',
    peer_shop_n = '%s ещё в магазине',
    game_full = 'У хоста уже 4 игрока',
    port_busy = 'Порт %d занят: кооп уже запущен в другом окне?',
    per_player = 'Цель × число игроков',
    score_n = 'Общий счёт %s / %s ',
    host_ok_n = 'Кооп: хост, игроков: %d',
    wish_sel_n = '%s хочет: ВЫБРАТЬ %s',
    wish_skip_n = '%s хочет: ПРОПУСТИТЬ %s',
    firewall = 'Windows спросит про брандмауэр: разрешите доступ',
    windows_menu = 'Окна и геймпады...',
    host_name = 'хост',
    bank = 'Общий банк',
    buy_for = 'Покупка джокеров другим',
    buy_title = 'Подержи джокера над игроком, чтобы купить ему',
    buy_off = 'покупка выключена',
    buy_room = 'если есть место',
    mods_diff = 'Моды не совпадают с %s! Только у тебя: %s. Только у него: %s',
    give_cons = 'Передача расходников',
    give_title_card = 'Подержи карту над игроком, чтобы передать',
    give_cards = 'Передача карт из руки',
    give_to_deck = 'в колоду',
    buy_money = 'не хватает денег',
    rules_menu = 'Правила игры...',
    rules_title = 'Правила игры',
    share_menu = 'Обмен и просмотр...',
    share_title = 'Обмен и просмотр',
    view = 'Просмотр экранов',
    view_on = 'можно',
    view_help = 'Tab (на геймпаде Select) - экран следующего игрока',
    view_wait = 'жду данные...',
    view_keys = 'Tab / Select - дальше    Esc / B - закрыть',
    view_hands = 'Руки',
    view_discards = 'Сбросы',
    view_ante = 'Анте',
    view_round = 'Раунд',
    view_jokers = 'Джокеры',
    view_cons = 'Расходники',
    view_target = 'Цель',
    view_tag = 'Тег',
    view_shop = 'Магазин',
    view_voucher = 'Ваучер',
    view_packs = 'Паки',
    view_pack = 'Открытый пак',
    view_play = 'Сыграно',
    view_hand = 'Рука',
    view_deck = 'Колода',
    view_table = 'Стол',
    view_deck_n = 'Карт в колоде: %d',
    copy_title = 'Экран: %s',
    copy_keys = 'Tab / Select - дальше   D / Y - колода   Esc / B - закрыть',
    copy_scoring = 'Подсчёт...',
    wait_others = 'Ждём остальных',
    won_wait_n = 'Блайнд побеждён! Ждём, пока остальные доиграют',
    out_wait_n = 'Руки закончились. Ждём остальных',
    give = 'Передача джокеров',
    give_off = 'нельзя',
    give_room = 'если есть место (без вечных)',
    give_room_eternal = 'если есть место (с вечными)',
    give_always = 'в любом случае',
    give_title = 'Подержи джокера над игроком, чтобы передать',
    give_full = 'нет места',
    give_busy = 'занят',
    give_eternal = 'вечного нельзя',
    give_hold = 'держи...',
    give_release = 'отпусти!',
    give_got = '%s передал вам: %s',
    give_sent = '%s получил: %s',
    give_no = '%s не может принять: %s',
    not_ready = 'Ещё не готовы: %s',
    ph_shop = 'магазин', ph_round = 'в раунде', ph_eval = 'подсчёт', ph_menu = 'в меню',
    ph_blind = 'выбор блайнда', ph_over = 'проиграл', ph_away = 'нет связи',
    disconnect = 'Выключить кооп',
    diff = 'Сложность блайндов (хост)',
    pad = 'Геймпад №1 управляет',
    deck_mode = 'Колода и ставка',
    deck_shared = 'общие',
    deck_own = 'у каждого свои',
    guest_settings = 'Настройки хоста:',
    host_starts = 'Забег начинает хост',
    pad_guest = 'окном гостя',
    pad_host = 'окном хоста',
    side = 'Окно хоста (мышь)',
    side_right = 'справа',
    side_left = 'слева',
    off = 'Кооп выключен',
    host_wait = 'Кооп: хост, ждём напарника',
    host_ok = 'Кооп: хост, напарник на месте',
    guest_wait = 'Кооп: подключаемся к хосту...',
    guest_ok = 'Кооп: подключено к хосту',
    score = 'Общий счёт %s / %s   (вы %s + напарник %s)',
    wait_partner = 'Ждём напарника',
    wait_host = 'Ждём, пока хост выберет блайнд',
    host_picks = 'Блайнд выбирает хост',
    won_wait = 'Блайнд побеждён! Ждём, пока напарник доиграет',
    out_wait = 'Руки закончились. Ждём напарника',
    peer_shop = 'Напарник ещё в магазине',
    peer_menu = 'Напарник в меню',
    peer_over = 'Напарник проиграл',
    peer_new = 'Напарник начал новый забег',
    lost_conn = 'Связь с напарником потеряна',
    ver = 'Разные версии мода: %s и %s',
    shared_menu = 'Что общее...',
    shared_title = 'Что общее, а что у каждого своё',
    levels = 'Уровни рук (планеты)',
    levels_off = 'у каждого свои',
    levels_planets = 'общие: планеты',
    levels_all = 'общие: все прокачки',
    peer_level = 'Напарник прокачал: %s (ур. %s)',
    layout = 'Окна при запуске',
    layout_keep = 'как стояли',
    layout_halves = 'половинки экрана',
    tags = 'Теги за пропуск',
    tags_own = 'у каждого свой',
    tags_both = 'оба тега обоим',
    peer_tag = 'Тег от напарника: %s',
    hands = 'Секретные комбинации',
    hands_own = 'у каждого свои',
    hands_shared = 'общие',
    peer_hand = 'Напарник открыл: %s',
    wish_sel = 'Напарник хочет: ВЫБРАТЬ %s',
    wish_skip = 'Напарник хочет: ПРОПУСТИТЬ %s',
    wish_sent = 'Выбирает хост. Он видит, что ты хочешь',
    resume = 'Напарник в забеге: продолжаю сохранение',
    other_run = 'У напарника другой забег: нажми "Продолжить" или начни новый',
    own_start = 'Колоды у каждого свои: начни свой забег',
    boss_wait = 'Ждём босса от хоста',
    peer_boss = 'Напарник перебросил босса: %s',
    peer_tag_label = 'Тег напарника',
    peer_ante = 'Напарник откатил анте: теперь анте %s',
  },
  en = {
    mod_desc_1 = "Co-op for 2-4 players: windows on one PC and/or over the network.", mod_desc_2 = "Everyone plays their own run, the blind score is shared.", mod_desc_3 = "Settings: the %s button in the main menu.", mod_open = "Open the %s menu",
    menu_button = 'CO-OP',
    title = 'Co-op (2-4 players)',
    two_windows = 'Play together (2 windows)',
    play_windows = 'Play together (%d windows)',
    windows = 'Windows on this PC',
    net = 'Players from other PCs',
    net_off = 'no',
    net_on = 'yes',
    host_only = 'Host: network players only',
    join = 'Join by address',
    join_title = 'Host address',
    join_hint = "The host's IP in Radmin VPN / ZeroTier / your LAN",
    join_go = 'Join',
    paste = 'Paste',
    my_addr = 'Address for friends: %s',
    no_addr = "This PC's address was not found",
    players = 'Players: %s',
    you = 'you',
    partner = 'Partner',
    player_n = 'Player %d',
    peer_left = '%s left',
    peer_joined = '%s joined',
    peer_new_n = '%s started a new run',
    peer_shop_n = '%s is still in the shop',
    game_full = 'The host already has 4 players',
    port_busy = 'Port %d is busy: is co-op already running in another window?',
    per_player = 'Target x number of players',
    score_n = 'Shared score %s / %s ',
    host_ok_n = 'Co-op: host, %d players',
    wish_sel_n = '%s wants to: SELECT %s',
    wish_skip_n = '%s wants to: SKIP %s',
    firewall = 'Windows will ask about the firewall: allow access',
    windows_menu = 'Windows and gamepads...',
    host_name = 'host',
    bank = 'Shared bank',
    buy_for = 'Buying jokers for others',
    buy_title = 'Hold the joker over a player to buy it for them',
    buy_off = 'buying is off',
    buy_room = 'if there is room',
    mods_diff = 'Mods differ from %s! Only you: %s. Only them: %s',
    give_cons = 'Giving consumables',
    give_title_card = 'Hold the card over a player to give it',
    give_cards = 'Giving cards from the hand',
    give_to_deck = 'into the deck',
    buy_money = 'not enough money',
    rules_menu = 'Game rules...',
    rules_title = 'Game rules',
    share_menu = 'Sharing and viewing...',
    share_title = 'Sharing and viewing',
    view = 'Viewing screens',
    view_on = 'allowed',
    view_help = "Tab (gamepad: Select) - the next player's screen",
    view_wait = 'waiting for data...',
    view_keys = 'Tab / Select - next    Esc / B - close',
    view_hands = 'Hands',
    view_discards = 'Discards',
    view_ante = 'Ante',
    view_round = 'Round',
    view_jokers = 'Jokers',
    view_cons = 'Consumables',
    view_target = 'Target',
    view_tag = 'Tag',
    view_shop = 'Shop',
    view_voucher = 'Voucher',
    view_packs = 'Packs',
    view_pack = 'Open pack',
    view_play = 'Played',
    view_hand = 'Hand',
    view_deck = 'Deck',
    view_table = 'Table',
    view_deck_n = 'Cards in the deck: %d',
    copy_title = 'Screen: %s',
    copy_keys = 'Tab / Select - next   D / Y - deck   Esc / B - close',
    copy_scoring = 'Scoring...',
    wait_others = 'Waiting for the others',
    won_wait_n = 'Blind beaten! Waiting for the others to finish',
    out_wait_n = 'Out of hands. Waiting for the others',
    give = 'Giving jokers',
    give_off = 'not allowed',
    give_room = 'if there is room (no Eternal)',
    give_room_eternal = 'if there is room (Eternal too)',
    give_always = 'always',
    give_title = 'Hold the joker over a player to give it',
    give_full = 'no room',
    give_busy = 'busy',
    give_eternal = 'no Eternal',
    give_hold = 'hold...',
    give_release = 'let go!',
    give_got = '%s gave you: %s',
    give_sent = '%s got: %s',
    give_no = '%s cannot take it: %s',
    not_ready = 'Not ready yet: %s',
    ph_shop = 'shop', ph_round = 'in a round', ph_eval = 'cash out', ph_menu = 'in the menu',
    ph_blind = 'blind screen', ph_over = 'lost', ph_away = 'no connection',
    disconnect = 'Turn co-op off',
    diff = 'Blind difficulty (host)',
    pad = 'Gamepad #1 drives',
    deck_mode = 'Deck and stake',
    deck_shared = 'shared',
    deck_own = 'each their own',
    guest_settings = 'Host settings:',
    host_starts = 'The host starts the run',
    pad_guest = 'guest window',
    pad_host = 'host window',
    side = 'Host window (mouse)',
    side_right = 'right',
    side_left = 'left',
    off = 'Co-op off',
    host_wait = 'Co-op: host, waiting for partner',
    host_ok = 'Co-op: host, partner connected',
    guest_wait = 'Co-op: connecting to host...',
    guest_ok = 'Co-op: connected to host',
    score = 'Shared score %s / %s   (you %s + partner %s)',
    wait_partner = 'Waiting for partner',
    wait_host = 'Waiting for the host to pick a blind',
    host_picks = 'The host picks blinds',
    won_wait = 'Blind beaten! Waiting for partner to finish',
    out_wait = 'Out of hands. Waiting for partner',
    peer_shop = 'Partner is still in the shop',
    peer_menu = 'Partner is in the menu',
    peer_over = 'Partner lost',
    peer_new = 'Partner started a new run',
    lost_conn = 'Lost connection to partner',
    ver = 'Mod versions differ: %s and %s',
    shared_menu = 'What is shared...',
    shared_title = 'What is shared and what is your own',
    levels = 'Hand levels (planets)',
    levels_off = 'each their own',
    levels_planets = 'shared: planets',
    levels_all = 'shared: all upgrades',
    peer_level = 'Partner leveled up: %s (lvl %s)',
    layout = 'Windows on start',
    layout_keep = 'as they were',
    layout_halves = 'screen halves',
    tags = 'Skip tags',
    tags_own = 'each their own',
    tags_both = 'both tags to both',
    peer_tag = 'Tag from partner: %s',
    hands = 'Secret hands',
    hands_own = 'each their own',
    hands_shared = 'shared',
    peer_hand = 'Partner found: %s',
    wish_sel = 'Partner wants to: SELECT %s',
    wish_skip = 'Partner wants to: SKIP %s',
    wish_sent = 'The host picks. The host sees what you want',
    resume = 'Partner is in a run: continuing the save',
    other_run = 'Partner is in another run: press Continue or start a new one',
    own_start = 'Own decks: start your run',
    boss_wait = 'Waiting for the boss from the host',
    peer_boss = 'Partner rerolled the boss: %s',
    peer_tag_label = "Partner's tag",
    peer_ante = 'Partner moved the ante back: now ante %s',
  },
}
-- other languages come from duo_lang.lua (appended before this file)
for k, v in pairs(DUO_LANG or {}) do STR[k] = v end

-- the game's language codes: en-us, ru, de, fr, es_ES, es_419, it, pt_BR, pl, nl, id,
-- ja, ko, zh_CN, zh_TW. Full code first (zh_CN / zh_TW differ), then the first two letters.
function DUO_ES()
  local l = G and G.SETTINGS and G.SETTINGS.language
  return type(l) == 'string' and l:sub(1, 2) == 'es'
end
DUO_SPANISH = {
  ['Layout and controllers'] = 'Distribución y mandos',
  ['Table and spectator'] = 'Mesa y espectador',
  ['Rules'] = 'Reglas',
  ['Blind multiplier'] = 'Multiplicador de ciegas',
  ['Multiply by players'] = 'Multiplicar por jugadores',
  ['Decks'] = 'Barajas',
  ['Same deck'] = 'Misma baraja',
  ['Individual'] = 'Individuales',
  ['Spectator mode'] = 'Modo espectador',
  ['On'] = 'Activado',
  ['Off'] = 'Desactivado',
  ['No'] = 'No',
  ['Yes'] = 'Sí',
  ['Shared money'] = 'Dinero compartido',
  ['Host\'s settings'] = 'Ajustes del anfitrión',
  ['Keep'] = 'Conservar',
  ['Split screen'] = 'Pantalla dividida',
  ['Windows'] = 'Ventanas',
  ['Controller'] = 'Control con mando',
  ['Guest'] = 'Invitado',
  ['Host'] = 'Anfitrión',
  ['Right'] = 'Derecha',
  ['Left'] = 'Izquierda',
  ['Join a room'] = 'Unirse a una sala',
  ['Type or paste the host\'s address'] = 'Escribe o pega la dirección del anfitrión',
  ['Left: '] = 'Le quedan ',
  [' of '] = ' de ',
  ['Full deck: '] = 'Baraja completa: ',
  ['View full deck'] = 'Ver baraja completa',
  ['View cards left'] = 'Ver lo que le queda',
  ['Back to their table'] = 'Volver a su mesa',
  ['Deck hidden while there are face-down cards'] = 'Mazo oculto mientras haya cartas boca abajo',
  ['Loading their deck...'] = 'Cargando su baraja...',
  ['Poker hands  /  '] = 'Manos de póker  /  ',
  ['P'] = 'J',
  ['Waiting for partner\'s data'] = 'Esperando datos del compañero',
  ['In shop'] = 'En tienda',
  ['Ready'] = 'Listo',
  ['Preparing'] = 'Preparando',
  ['Cashing out'] = 'Cobrando',
  ['Over'] = 'Fin',
  ['In a pack'] = 'En sobre',
  ['Using card'] = 'Usando carta',
  ['Scoring'] = 'Puntuando',
  ['Discarding'] = 'Descartando',
  ['Waiting'] = 'Esperando',
  ['Playing'] = 'Jugando',
  ['Menu'] = 'Menú',
  ['Watching'] = 'Mirando',
  ['Offline'] = 'Sin conexión',
  ['Different version'] = 'Otra versión',
  ['Partner'] = 'Compañero',
  ['Blind recovered'] = 'Ciega recuperada',
  ['Reconnected'] = 'Conexión recuperada',
  ['Individual hand levels'] = 'Niveles individuales',
  ['One tag from the host per player'] = 'Una etiqueta del anfitrión por jugador',
  ['Individual secret hands'] = 'Manos secretas individuales',
  ['No trading / One hand per player'] = 'Sin intercambios / Una mano por jugador',
  ['Spectating off'] = 'Espectador desactivado',
  ['Spectating on'] = 'Espectador activado',
  ['Individual money'] = 'Dinero individual',
  ['When you run out of hands'] = 'Al quedarte sin manos',
  ['Stay at my table'] = 'Seguir en mi mesa',
  ['Watch partner'] = 'Ver al compañero',
  ['Tab   View table      Right click   Ping card'] = 'Tab   Ver mesa      Clic derecho   Señalar carta',
  ['You'] = 'Tú',
  ['Different versions · Both of you, update the mod'] = 'Versiones distintas · Actualizad el mod los dos',
  ['Watching you'] = 'Te está viendo',
  [' spectators'] = ' espectadores',
  [' different version'] = ' otra versión',
  ['Watching '] = 'Viendo a ',
  ['Play a hand'] = 'Juega una mano',
  ['Waiting for '] = 'Falta ',
  [' hand'] = ' mano',
  [' hands'] = ' manos',
  ['   Best '] = '   Mejor ',
  ['Blind defeated!'] = '¡Ciega superada!',
  ['Round over'] = 'Fin de ronda',
  ['SKIP'] = 'SALTAR',
  ['SELECT'] = 'ELEGIR',
  ['My table'] = 'Mi mesa',
  ['View table'] = 'Ver mesa',
  ['Default'] = 'Por defecto',
  ['Blue'] = 'Azul',
  ['Red'] = 'Rojo',
  ['Green'] = 'Verde',
  ['Purple'] = 'Morado',
  ['Gold'] = 'Dorado',
  ['Voucher: '] = 'Vale: ',
  ['Boss disabled: target drops to '] = 'Jefe desactivado: la meta baja a ',
  ['Backup not available'] = 'Copia no disponible',
  ['No shared backup available'] = 'Sin copia común disponible',
  ['−  Sold'] = '−  Vendió',
  ['+  Voucher'] = '+  Vale',
  ['+  Joker'] = '+  Comodín',
  [' wants to recover the run'] = ' quiere recuperar la partida',
  ['The host went back to the main menu'] = 'El anfitrión volvió al menú principal',
  ['Co-op'] = 'Cooperativo',
  ['Waiting for connection'] = 'Esperando conexión',
  ['Code   '] = 'Código   ',
  ['Creating Steam room...'] = 'Creando sala en Steam...',
  ['Copy code'] = 'Copiar código',
  ['Connected over Steam'] = 'Conexión por Steam',
  ['Copy IP'] = 'Copiar IP',
  ['Recover run'] = 'Recuperar partida',
  ['Play on this PC'] = 'Jugar en este PC',
  ['Play over Steam'] = 'Jugar por Steam',
  ['Create room by IP'] = 'Crear sala por IP',
  ['Join by IP'] = 'Unirse por IP',
  ['Nickname and controls'] = 'Apodo y controles',
  ['Recent plays'] = 'Últimas jugadas',
  ['Co-op history'] = 'Historial dúo',
  ['Restart to use '] = 'Reiniciar para usar la ',
  ['Updates'] = 'Actualizaciones',
  ['Windows and connection'] = 'Ventanas y conexión',
  ['Disconnect'] = 'Desconectar',
  ['No plays yet'] = 'Sin jugadas todavía',
  ['Win'] = 'Victoria',
  ['Loss'] = 'Derrota',
  ['Ante '] = 'Apuesta ',
  ['Round '] = 'Ronda ',
  ['points'] = 'puntos',
  ['No finished runs yet'] = 'Aún no hay partidas terminadas',
  ['Win or lose, your finished runs show up here'] = 'Al acabar una, ganéis o perdáis, aparecerá aquí',
  ['Runs'] = 'Partidas',
  ['Wins'] = 'Victorias',
  ['Record'] = 'Récord',
  ['Page '] = 'Página ',
  ['Installed version: '] = 'Versión instalada: ',
  ['Restart now'] = 'Reiniciar ahora',
  ['Check now'] = 'Buscar ahora',
  ['Update when the game starts'] = 'Actualizar al abrir el juego',
  ['Automatic'] = 'Automático',
  ['Don\'t check'] = 'No buscar',
  ['Downloaded from GitHub and verified before installing'] = 'Se descargan de GitHub y se comprueban antes de instalarse',
  ['Version '] = 'Versión ',
  [' installed. Restart to use it'] = ' instalada. Reinicia para usarla',
  ['Mod updated'] = 'Mod actualizado',
  ['You now have version '] = 'Ya tienes la versión ',
  ['. Restart to use it.'] = '. Reinicia para usarla.',
  ['Tell your partner: you both need the same version'] = 'Avisa a tu compañero: los dos necesitáis la misma',
  ['Later'] = 'Más tarde',
  ['   /   Round '] = '   /   Ronda ',
  ['Shop'] = 'Tienda',
  ['Blind select'] = 'Selección',
  ['Blind'] = 'Ciega',
  ['You both have to confirm within 30 seconds.'] = 'Ambos debéis confirmar en 30 segundos.',
  ['Continuing will replace the current save.'] = 'Al continuar, el guardado actual se sustituirá.',
  ['Confirm recovery'] = 'Confirmar recuperación',
  ['No shared backup. Both go back to the main menu.'] = 'Sin copia común. Volved ambos al menú principal.',
  ['Search again'] = 'Buscar de nuevo',
  ['IP copied: '] = 'IP copiada: ',
  ['No IP available'] = 'No hay IP disponible',
  ['The room is still being created'] = 'La sala aún se está creando',
  ['Code copied: '] = 'Código copiado: ',
  ['Create room'] = 'Crear sala',
  ['Join with a code'] = 'Unirse con un código',
  ['Your friends\' rooms'] = 'Salas de tus amigos',
  ['Join '] = 'Unirse a ',
  ['a friend'] = 'un amigo',
  ['None open right now. They will show up here'] = 'Ninguna abierta ahora. Aparecerán aquí solas',
  ['You both need Steam running and different accounts'] = 'Los dos necesitáis Steam abierto y cuentas distintas',
  ['Room code'] = 'Código de la sala',
  ['Type or paste the code your friend gives you'] = 'Escribe o pega el código que te pase tu amigo',
  ['Paste'] = 'Pegar',
  ['Join'] = 'Unirse',
  ['Your partner already uses that color'] = 'Tu compañero ya usa ese color',
  ['Your nickname and color'] = 'Tu apodo y color',
  ['Nickname'] = 'Apodo',
  ['Up to 10 letters or numbers, no accents'] = 'Hasta 10 letras o números, sin tildes ni ñ',
  ['Your color'] = 'Tu color',
  ['Save'] = 'Guardar',
  ['Tab   View table      Esc   Back'] = 'Tab   Ver mesa      Esc   Volver',
  ['Right click   Ping the table'] = 'Clic derecho   Hacer ping en la mesa',
  ['Run info   /   Poker hands   Team level'] = 'Info partida   /   Manos de póker   Nivel del dúo',
  ['Windows on this PC'] = 'Ventanas en este PC',
  ['Connection'] = 'Conexión',
  ['This PC only'] = 'Solo este PC',
  ['LAN / VPN'] = 'Red local / VPN',
  ['Waiting for partner...'] = 'Esperando al compañero...',
  [' hands   /   '] = ' manos   /   ',
  [' discards'] = ' descartes',
  ['Co-op summary'] = 'Resumen dúo',
  ['Team victory!'] = '¡Victoria en equipo!',
  ['Game over'] = 'Fin de partida',
  ['Points'] = 'Puntos',
  ['Contribution'] = 'Aportación',
  ['Best hand'] = 'Mejor mano',
  ['Best score'] = 'Mejor puntuación',
  ['Most played'] = 'Más jugada',
  ['Money spent'] = 'Dinero gastado',
  ['Jokers bought'] = 'Comodines comprados',
  ['Blinds saved'] = 'Ciegas salvadas',
  ['Total  '] = 'Total  ',
  ['Record  '] = 'Récord  ',
  ['Continue'] = 'Continuar',
  ['Steam is offline'] = 'Steam está sin conexión',
  ['Open Steam and restart the game'] = 'Abre Steam y reinicia el juego',
  ['Steam can\'t be used on this computer'] = 'No se puede usar Steam en este equipo',
  ['That code is not valid'] = 'Ese código no es válido',
  ['That room no longer exists'] = 'Esa sala ya no existe',
  ['The room is full'] = 'La sala está llena',
  ['Steam did not respond'] = 'Steam no ha contestado',
  ['Steam couldn\'t create the room'] = 'Steam no ha podido crear la sala',
  ['Couldn\'t join the room'] = 'No se ha podido entrar en la sala',
  ['No response from the host. Still trying'] = 'Sin respuesta del anfitrión. Sigo intentándolo',
  ['Not checked yet'] = 'Sin comprobar todavía',
  ['Checking for a new version...'] = 'Buscando una versión nueva...',
  ['You have the latest version'] = 'Tienes la última versión',
  ['Downloading version %s...'] = 'Descargando la versión %s...',
  ['Version %s installed. Restart to use it'] = 'Versión %s instalada. Reinicia para usarla',
  ['Can\'t find the mod folder'] = 'No encuentro la carpeta del mod',
  ['The downloaded file can\'t be opened'] = 'El archivo descargado no se puede abrir',
  ['The new version is damaged'] = 'La versión nueva está dañada',
  ['The downloaded file doesn\'t contain the mod'] = 'El archivo descargado no contiene el mod',
  ['The downloaded version doesn\'t match the announced one'] = 'La versión descargada no coincide con la anunciada',
  ['Couldn\'t write to the mod folder'] = 'No se pudo escribir en la carpeta del mod',
  ['Can\'t reach GitHub'] = 'Sin conexión con GitHub',
  ['GitHub gave a bad response. Try again later'] = 'GitHub no ha contestado bien. Prueba más tarde',
  ['Can\'t understand GitHub\'s response'] = 'No entiendo la respuesta de GitHub',
  ['The version '] = 'La versión ',
  [' has no verifiable file'] = ' no tiene un archivo comprobable',
  ['Couldn\'t download version '] = 'No se pudo descargar la versión ',
  ['The download was damaged. Try again'] = 'La descarga llegó dañada. Prueba otra vez',
  ['Couldn\'t install the new version'] = 'No se pudo instalar la versión nueva',
  ['Invite friends'] = 'Invitar amigos',
  ['In Balatro'] = 'En Balatro',
  ['Online'] = 'Conectado',
  ['In another game'] = 'En otro juego',
  ['Click a name to send them a Steam invite'] = 'Pulsa un nombre y le llegará la invitación por Steam',
  ['No friends online right now. They will show up here'] = 'Ningún amigo conectado ahora. Aparecerán aquí solos',
  ['Your friend needs Balatro Coop open to accept'] = 'Tu amigo debe tener abierto Balatro Coop para aceptar',
  ['Invite sent to '] = 'Invitación enviada a ',
  ['Steam couldn\'t send the invite'] = 'Steam no ha podido enviar la invitación',
  [' invited you. Go back to the main menu to join'] = ' te invita. Vuelve al menú principal para unirte',
  [' invites you to play'] = ' te invita a jugar',
  ['Invitation'] = 'Invitación',
  ['That is not a Balatro Coop room'] = 'Esa sala no es de Balatro Coop',
  ['Invited'] = 'Ya invitado',
}
function DUO_T(text)
  return DUO_ES() and DUO_SPANISH[text] or text
end
function DUO_L(key)
  local code = DUO_ES() and 'es_ES' or 'en'
  local t = STR[code] or STR[code:sub(1, 2)] or STR.en
  return t[key] or STR.en[key] or key
end
local labels11={windows_menu='Distribución y mandos',share_title='Mesa y espectador',rules_title='Reglas',diff='Multiplicador de ciegas',per_player='Multiplicar por jugadores',deck_mode='Barajas',deck_shared='Misma baraja',deck_own='Individuales',view='Modo espectador',view_on='Activado',give_off='Desactivado',net_off='No',net_on='Sí',bank='Dinero compartido',guest_settings='Ajustes del anfitrión',layout_keep='Conservar',layout_halves='Pantalla dividida',layout='Ventanas',pad='Control con mando',pad_guest='Invitado',pad_host='Anfitrión',side='Anfitrión',side_right='Derecha',side_left='Izquierda',join_title='Unirse a una sala',join_hint='Escribe o pega la dirección del anfitrión'}
local function L(k)return DUO_ES() and labels11[k] or DUO_L(k) end

------------------------------------------------------------------ logging
-- Flight recorder: one line per event, read by the test checker.
local LOG_FILE = 'duo_log.txt'
function D.log(fmt, ...)
  local ok, msg = pcall(string.format, fmt, ...)
  if not ok then msg = tostring(fmt) end
  local line = string.format('%.3f %s %s', love.timer.getTime(), D.role or '-', msg)
  print('[DUO] ' .. line)
  pcall(love.filesystem.append, LOG_FILE, line .. '\n')
end

local function num(x) return string.format('%.17g', x or 0) end

------------------------------------------------------------ save identity
-- The second window must not share a save folder with the first one.
-- It gets its own identity; on first start it copies the profile (unlocks).
local function copy_profile(from_identity)
  local base = love.filesystem.getAppdataDirectory() .. '/' .. from_identity .. '/'
  for _, f in ipairs({'settings.jkr', '1/profile.jkr', '1/meta.jkr'}) do
    if not love.filesystem.getInfo(f) then
      local h = io.open(base .. f, 'rb')
      if h then
        local data = h:read('*a'); h:close()
        if f:find('/') then love.filesystem.createDirectory('1') end
        love.filesystem.write(f, data)
        -- the window settings came from the other window: don't stack on top of it
        if f == 'settings.jkr' then D.fresh_profile = true end
      end
    end
  end
end

-- 0.6.x kept the second window in %APPDATA%\BalatroDuoP2. 0.7.0 keeps every extra window
-- in one folder, %APPDATA%\BalatroDuo\P2..P4: take window 2's files (and its saved run)
-- over once, the old folder stays as it was.
local MOVE_FILES = {'settings.jkr', 'duo_config.txt', 'duo_window.txt', 'duo_uid.txt'}
for _, p in ipairs({'1', '2', '3'}) do
  for _, f in ipairs({'profile.jkr', 'meta.jkr', 'save.jkr'}) do MOVE_FILES[#MOVE_FILES + 1] = p .. '/' .. f end
end
local function take_old_folder(old_identity)
  if love.filesystem.getInfo('settings.jkr') then return end
  local base = love.filesystem.getAppdataDirectory() .. '/' .. old_identity .. '/'
  local n = 0
  for _, f in ipairs(MOVE_FILES) do
    local h = io.open(base .. f, 'rb')
    if h then
      local data = h:read('*a'); h:close()
      local dir = f:match('^(%d)/')
      if dir then love.filesystem.createDirectory(dir) end
      love.filesystem.write(f, data)
      n = n + 1
    end
  end
  D.moved_files = n
end

do
  D.slot = D.args.guest and math.max(2, math.min(D.MAX_PLAYERS, D.args.slot or 2)) or nil
  local identity = D.args.identity or (D.slot and ('BalatroDuo/P' .. D.slot)) or nil
  if identity then
    local old = love.filesystem.getIdentity()
    love.filesystem.setIdentity(identity)
    if D.slot == 2 and not D.args.identity then take_old_folder('BalatroDuoP2') end
    copy_profile(old)
  end
  -- keep the previous log: after a crash and restart the interesting part is in there
  local old_log = love.filesystem.read(LOG_FILE)
  if old_log and #old_log > 0 then pcall(love.filesystem.write, 'duo_log_prev.txt', old_log) end
  pcall(love.filesystem.write, LOG_FILE, '')
end

------------------------------------------------------------------- config
-- Host settings (the guest gets them over the network and never saves them).
-- deck_mode: 'shared' = the host's run start starts the guest's run with the
-- same deck and stake; 'own' = each player picks their own.
-- host_side: where the host window (mouse) goes in "Play together"; the guest takes the other half.
-- layout: 'keep' = each window starts as it was last time (game's own screen mode and
-- monitor, saved position for windowed); 'halves' = always put both on screen halves.
-- levels: hand levels shared between players: 'off', 'planets' (Planet cards, Black Hole)
-- or 'all' (any level up, e.g. Space Joker, Burnt Joker, Orbital Tag). Level downs (The Arm)
-- never cross over: each player plays against their own boss.
-- windows: how many windows "Play together" opens on this PC (2..4).
-- net: 'on' = the host also takes players from other PCs (listens on every network,
-- e.g. a Radmin VPN / ZeroTier / LAN address); 'off' = this PC only.
-- per_player: 'on' = the blind target is also multiplied by the number of players.
D.cfg = {nick11='',col11='0',upd11='on',auto10='off',diff = 2, address = '127.0.0.1', bind = '127.0.0.1', pad_first = 'guest', deck_mode = 'shared',
  host_side = 'right', layout = 'keep', levels = 'off', tags = 'own', hands = 'own',
  windows = 2, net = 'off', per_player = 'off', give = 'room', view = 'on', bank = 'off', buy_for = 'room', give_cons = 'room', give_cards = 'on'}
-- tags: 'own' = vanilla; 'both' = a skip gives each player their own tag plus the
-- partner's (host's first). Boss Tag is never copied: the host's boss reroll is already synced.
-- hands: 'shared' = a secret hand (Five of a Kind, Flush House, Flush Five) one player
-- found shows up for the other too, and its planet can appear in their shops.
local CFG_KEYS = {'nick11','col11','upd11','auto10','diff', 'address', 'bind', 'pad_first', 'deck_mode', 'host_side', 'layout', 'levels',
  'tags', 'hands', 'windows', 'net', 'per_player', 'give', 'view', 'bank', 'buy_for', 'give_cons', 'give_cards'}
local CFG_FILE = 'duo_config.txt'
function D.load_cfg()
  local s = love.filesystem.read(CFG_FILE)
  if not s then return end
  for k, v in s:gmatch('([%w_]+)[ \t]*=[ \t]*([^\r\n]*)') do
    v = v:gsub('%s+$', '')
    if k == 'diff' or k == 'windows' then D.cfg[k] = tonumber(v) or D.cfg[k] else D.cfg[k] = v end
  end
end
function D.save_cfg()
  local lines = {'# Balatro Coop settings'}
  for _, k in ipairs(CFG_KEYS) do
    lines[#lines + 1] = k .. '=' .. ((k == 'diff' or k == 'windows') and num(D.cfg[k]) or tostring(D.cfg[k]))
  end
  love.filesystem.write(CFG_FILE, table.concat(lines, '\n') .. '\n')
end
function D.shared_deck() return D.cfg.deck_mode ~= 'own' end
function D.guest_side() return D.cfg.host_side == 'left' and 'right' or 'left' end
-- Host: push the settings the guest must follow.
function D.send_cfg()
  if D.role == 'host' then
    D.send({t = 'cfg', d = num(D.cfg.diff), pf = D.cfg.pad_first, dm = D.cfg.deck_mode, hs = D.cfg.host_side,
      ly = D.cfg.layout, lv = D.cfg.levels, tg = D.cfg.tags, hd = D.cfg.hands, pp = D.cfg.per_player,
      w = D.cfg.windows, gv = D.cfg.give, vw = D.cfg.view, bk = D.cfg.bank, bf = D.cfg.buy_for, gc = D.cfg.give_cons, gp = D.cfg.give_cards})
  end
end
function D.noTrades()
  D.cfg.levels,D.cfg.tags,D.cfg.hands='off','own','own'
  D.cfg.give,D.cfg.buy_for,D.cfg.give_cons,D.cfg.give_cards='off','off','off','off'
end
local function apply_args()
  if D.args.diff then D.cfg.diff = D.args.diff end
  if D.args.layout then D.cfg.layout = D.args.layout end
  if D.args.levels then D.cfg.levels = D.args.levels end
  if D.args.tags then D.cfg.tags = D.args.tags end
  if D.args.address then D.cfg.address = D.args.address end
  if D.args.bind then D.cfg.bind = D.args.bind end
  if D.args.windows then D.cfg.windows = D.args.windows end
  D.noTrades()
  if D.args.bank then D.cfg.bank = D.args.bank end
  D.cfg.windows = math.max(2, math.min(D.MAX_PLAYERS, math.floor(tonumber(D.cfg.windows) or 2)))
end
D.load_cfg()
apply_args()

------------------------------------------------------------------ network
-- One TCP line per message: "t=sc r=3 a=1200 f=<sender>". Non-blocking, polled each frame.
-- The host is the hub: every guest (another window on this PC or a player on another PC)
-- has one connection to it. The host passes each guest's messages on to the other
-- guests, so everybody hears everybody. f = the sender's player id (uid), which stays the
-- same across restarts (duo_uid.txt in the window's save folder).
local function in_run() return G.STAGE == G.STAGES.RUN and G.GAME and G.GAME.blind end
D.role = nil        -- 'host' | 'guest' | nil
D.active = false    -- at least one other player connected and said hello
D.peers = {}        -- uid -> {uid, slot, on, phase, round, ante, od, sync, tags, off_since}
D.links = {}        -- open connections: a guest has one (to the host), the host one per guest
D.inbox = {}

-- only the host acts on these; everything else a guest sends goes on to the other guests
local HOST_ONLY = {hb = true, hi = true, need = true}

local function encode(m)
  local parts = {}
  for k, v in pairs(m) do parts[#parts + 1] = k .. '=' .. tostring(v) end
  return table.concat(parts, ' ')
end
local function decode(line)
  local m = {}
  for k, v in line:gmatch('(%w+)=(%S+)') do m[k] = v end
  return m
end

local function load_uid()
  local s = love.filesystem.read('duo_uid.txt')
  s = s and s:match('^%s*(%w+)')
  if not s then
    -- two windows may start in the same second: mix in the timer's microseconds and the slot
    s = string.format('%x%05x%d', os.time() % 0x1000000, math.floor(love.timer.getTime() * 1e6) % 0x100000,
      D.slot or 1)
    love.filesystem.write('duo_uid.txt', s .. '\n')
  end
  return s
end
D.uid = load_uid()

function D.peer(uid)
  local P = D.peers[uid]
  if not P then
    P = {uid = uid, on = false}
    D.peers[uid] = P
  end
  return P
end

-- The other players, in slot order (host = 1). Players that left long ago are not listed.
function D.others(include_off)
  local list = {}
  local now = love.timer.getTime()
  for _, P in pairs(D.peers) do
    if P.on or (include_off and P.off_since and now - P.off_since < 90) then list[#list + 1] = P end
  end
  table.sort(list, function(a, b) return (a.slot or 9) < (b.slot or 9) end)
  return list
end
function D.player_count() return 1 + #D.others() end
function D.host_peer()
  for _, P in pairs(D.peers) do if P.slot == 1 then return P end end
end
-- "partner" when there are only two of us; else "host" / "P3"
function D.two_players() return D.player_count() <= 2 and #D.others(true) <= 1 end
function D.peer_name(P)
  if D.two_players() then return L('partner') end
  if P.slot == 1 then return L('host_name') end
  return 'P' .. tostring(P.slot or '?')
end

local function link_put(link, line) link.out = link.out .. line .. '\n' end

function D.send(m)
  if #D.links == 0 then return end
  m.f = D.uid
  local line = encode(m)
  for _, link in ipairs(D.links) do link_put(link, line) end
  if m.t ~= 'hb' and m.t ~= 'view' then D.log('send %s', line) end
end
local function send_to(link, m)
  m.f = D.uid
  local line = encode(m)
  link_put(link, line)
  D.log('send> %s', line)
end

-- Host: tell everybody who is connected, with their slot ("uid:slot,..."; slot 1 = host).
function D.send_roster()
  if D.role ~= 'host' then return end
  local parts = {D.uid .. ':1'}
  for _, link in ipairs(D.links) do
    local P = link.uid and D.peers[link.uid]
    if P and P.on then parts[#parts + 1] = P.uid .. ':' .. P.slot end
  end
  D.send({t = 'ros', l = table.concat(parts, ',')})
end

local function update_active()
  local was = D.active
  D.active = false
  for _, P in pairs(D.peers) do if P.on then D.active = true end end
  if was and not D.active then D.release_wait() end
end

local function peer_off(P, reason)
  if not P or not P.on then return end
  P.live=nil;P.duoPreview=nil;P.sync=nil;if reason~='stop' then D.rejoin10=true end
  P.on = false
  P.off_since = love.timer.getTime()
  D.log('peer off %s slot=%s %s', P.uid, tostring(P.slot), tostring(reason))
  D.toast(string.format(L('peer_left'), D.peer_name(P)))
end

local function close_link(link, reason)
  pcall(function() link.conn:close() end)
  for i, l in ipairs(D.links) do if l == link then table.remove(D.links, i); break end end
  if D.role == 'host' then
    peer_off(link.uid and D.peers[link.uid], reason)
    D.send_roster()
  else
    -- the host is gone: so is everybody else
    local had = D.active
    for _, P in pairs(D.peers) do peer_off(P, reason) end
    if had then D.toast(L('lost_conn')) end
  end
  update_active()
  D.log('disconnect %s', tostring(reason))
end

local function close_all(reason)
  while #D.links > 0 do close_link(D.links[1], reason) end
  D.peers = {}
  D.active = false
  D.release_wait()
end

-- Host: the next free slot for a new player (a returning player keeps its slot).
local function free_slot(uid, want)
  local used = {}
  for _, P in pairs(D.peers) do if P.uid ~= uid and P.on and P.slot then used[P.slot] = true end end
  local P = D.peers[uid]
  if P and P.slot and not used[P.slot] then return P.slot end
  if want and want >= 2 and want <= D.MAX_PLAYERS and not used[want] then return want end
  for s = 2, D.MAX_PLAYERS do if not used[s] then return s end end
end

function D.bind_address()
  if D.args.bind then return D.args.bind end
  if D.cfg.net == 'on' then return '*' end
  return D.cfg.bind or '127.0.0.1'
end

function D.start_host()
  if not socket_ok then return end
  D.stop()
  D.role = 'host'
  D.slot = 1
  D.load_cfg()
  apply_args()
  if D.args.deck_mode then D.cfg.deck_mode = D.args.deck_mode end
  D.allow_background_pads()
  local addr = D.bind_address()
  D.server = D.steam11 and D.steam11.on=='host' and D.steam11.net or socket.bind(addr, D.PORT)
  if D.server then D.server:settimeout(0) end
  D.log('host listen %s:%d %s', addr, D.PORT, tostring(D.server ~= nil))
  if not D.server then D.toast(string.format(L('port_busy'), D.PORT)) end
end

function D.start_guest(address)
  if not socket_ok then return end
  D.stop()
  D.role = 'guest'
  if address then D.cfg.address = address end
  D.allow_background_pads()
  D.next_connect = 0
  D.log('guest connect %s:%d slot=%s', D.cfg.address, D.PORT, tostring(D.slot))
end

function D.stop()
  D.rejoin10=nil
  close_all('stop')
  if D.server then pcall(function() D.server:close() end) end
  D.server, D.role = nil, nil
  D.launched, D.launch_at = nil, nil
  D.reset_run_state()
end

local function on_connected(c)
  c:settimeout(0)
  pcall(function() c:setoption('tcp-nodelay', true) end)
  local link = {conn = c, inbuf = '', out = '', last_rx = love.timer.getTime()}
  D.links[#D.links + 1] = link
  if D.role == 'guest' then
    -- ls = which local window this is (2..4) when "Play together" opened it
    send_to(link, {t = 'hi', v = D.VERSION, role = D.role, ls = D.slot or 0, md = D.mods_wire()})
  end
  return link
end

-- A player (re)joined: nothing sent before can be trusted to have arrived. Forget the
-- round statuses so round_update sends them again, everybody sends its state again, and
-- ask for the others' scores.
function D.on_hello(P)
  D.last10=nil
  if P then P.live=nil;P.duoPreview=nil end
  D.auto_resume_tried = nil
  -- (0.6 cancelled the pending "Play together" launch here: with two players a hello
  -- meant the guest window was back. With network players it kept the local windows from
  -- opening when a friend joined first (playtest 0.7.1); the launch skips each local
  -- window that is already connected by itself.)
  if in_run() and G.GAME.facing_blind then
    local r = D.R(G.GAME.round)
    if not r.ended then
      r.my_status = nil
      if P then local rp = D.RP(r, P.uid); rp.status, rp.playing = nil, nil end
    end
  end
  D.resend_state()
  D.send_tot(true)
end

function D.resend_state()
  D.sent_jk = nil
  D.sent_phase = nil
  D.sent_sync = nil
  D.hv_sent = {}
end

-- Host: a guest said hello.
local function host_hello(link, m)
  local uid = m.f
  if not uid then return end
  -- the same player on a new connection (its window restarted): drop the old one
  for _, l in ipairs(D.links) do
    if l ~= link and l.uid == uid then close_link(l, 'replaced'); break end
  end
  local slot = free_slot(uid, tonumber(m.ls))
  if not slot then
    D.log('REFUSE %s: game full', uid)
    send_to(link, {t = 'full'})
    link.closing = true
    return
  end
  link.uid = uid
  local P = D.peer(uid)
  P.slot, P.on, P.off_since, P.ls = slot, true, nil, tonumber(m.ls)
  P.phase, P.round, P.sync = nil, nil, nil
  P.version = m.v
  if m.v ~= D.VERSION then D.toast(string.format(L('ver'), D.VERSION, tostring(m.v))) end
  send_to(link, {t = 'hi', v = D.VERSION, role = 'host', slot = slot, md = D.mods_wire()})
  D.mods_compare(P, m.md)
  D.log('JOIN player %s slot=%d local=%s', uid, slot, tostring(m.ls))
  D.toast(string.format(L('peer_joined'), D.peer_name(P)))
  update_active()
  D.send_roster()
  D.send_cfg()
  -- everybody sends its state again, so the newcomer knows where each player is
  D.send({t = 'rs'})
  D.on_hello(P)
end

-- Guest: the host's roster.
local function on_roster(m)
  local seen = {}
  for uid, slot in (m.l or ''):gmatch('(%w+):(%d+)') do
    seen[uid] = true
    if uid == D.uid then
      D.slot = tonumber(slot)
    else
      local P = D.peer(uid)
      local was = P.on
      P.slot, P.on, P.off_since = tonumber(slot), true, nil
      if not was then D.log('peer on %s slot=%s', uid, slot) end
    end
  end
  for uid, P in pairs(D.peers) do
    if not seen[uid] then peer_off(P, 'roster') end
  end
  update_active()
end

local function read_link(link, now)
  while true do
    local line, err, partial = link.conn:receive('*l', link.inbuf)
    if line then
      link.inbuf = ''
      link.last_rx = now
      D.inbox[#D.inbox + 1] = {link = link, line = line}
    else
      if err == 'timeout' then link.inbuf = partial or ''; return true end
      close_link(link, err); return false
    end
  end
end

local function write_link(link)
  if link.out == '' then return true end
  local i, err, last = link.conn:send(link.out)
  local sent = i or last or 0
  if sent > 0 then link.out = link.out:sub(sent + 1) end
  if err == 'closed' then close_link(link, err); return false end
  return true
end

function D.net_update()
  if not D.role then return end
  local now = love.timer.getTime()
  if D.role == 'host' and D.server then
    -- several may be waiting
    for _ = 1, D.MAX_PLAYERS do
      local c = D.server:accept()
      if not c then break end
      on_connected(c)
      local ip, port = c:getpeername()
      D.log('accepted %s:%s', tostring(ip), tostring(port))
    end
  elseif D.role == 'guest' and D.steam11 and D.steam11.on then
    local c = #D.links == 0 and D.steam11.connect()
    if c then on_connected(c); D.log('connected steam') end
  elseif D.role == 'guest' and #D.links == 0 and now >= (D.next_connect or 0) then
    D.next_connect = now + 1
    local c = socket.tcp()
    c:settimeout(D.cfg.address == '127.0.0.1' and 0.05 or 0.3)
    if c:connect(D.cfg.address, D.PORT) then on_connected(c); D.log('connected %s', D.cfg.address)
    else c:close() end
  end
  if #D.links == 0 then return end
  -- receive
  for i = #D.links, 1, -1 do
    local link = D.links[i]
    if link then read_link(link, now) end
  end
  -- heartbeat
  if now - (D.last_hb or 0) > 1 then D.last_hb = now; D.send({t = 'hb'}) end
  for i = #D.links, 1, -1 do
    local link = D.links[i]
    if link and now - link.last_rx > 10 then close_link(link, 'timeout') end
  end
  -- handle (and, on the host, pass on to the other guests)
  while #D.inbox > 0 do
    local item = table.remove(D.inbox, 1)
    local m = decode(item.line)
    local from = item.link
    if D.role == 'host' then
      if m.t == 'hi' then host_hello(from, m)
      elseif from.uid and m.f == from.uid then
        if not HOST_ONLY[m.t] then
          for _, l in ipairs(D.links) do
            if l ~= from and l.uid then link_put(l, item.line) end
          end
        end
        D.handle(m, item.line)
      end
    else
      D.handle(m, item.line)
    end
  end
  -- send
  for i = #D.links, 1, -1 do
    local link = D.links[i]
    if link and write_link(link) and link.closing and link.out == '' then close_link(link, 'refused') end
  end
end

------------------------------------------------------------ run state
-- rounds[rid]: rid is G.GAME.round, the same on both sides because
-- blind selection is synced.
function D.reset_run_state()
  D.last10,D.useGuard,D.pack_open=nil,nil,nil
  D.rounds = {}
  D.actions = {}
  D.host_boss = nil
  D.host_bst = nil
  for _, P in pairs(D.peers or {}) do P.tags = nil end
  D.pending_tot = {}
  D.hv_sent = {}
  D.peer_known = {}
  D.next_target = nil
  D.own_easing = false
  D.wish, D.wishes = nil, nil
  D.nbc_pending = nil
  D.mismatch_since = nil
  D.blind_wait = nil
  D.release_wait()
  -- a fresh run on the guest: get the host's state again
  if D.role == 'guest' then D.send({t = 'need'}) end
end

-- r.mine: own points sent to the others; r.unsent: own points still counting.
-- r.p[uid]: each other player's part: theirs (in our total), pending (arrived, not added
-- yet), status ('done' / 'out'), playing (a hand of theirs is on its way).
function D.R(rid)
  rid = tonumber(rid) or 0
  local r = D.rounds[rid]
  if not r then
    r = {mine = 0, p = {}}
    D.rounds[rid] = r
  end
  return r
end
function D.RP(r, uid)
  local x = r.p[uid]
  if not x then
    x = {theirs = 0, pending = 0}
    r.p[uid] = x
  end
  return x
end
-- the other players' points already in our total / arrived and not added yet
function D.theirs(r)
  local n = 0
  for _, x in pairs(r.p) do n = n + x.theirs end
  return n
end
function D.pending(r)
  local n = 0
  for _, x in pairs(r.p) do n = n + x.pending end
  return n
end
function D.anyone_playing(r)
  for uid, x in pairs(r.p) do
    local P = D.peers[uid]
    if x.playing and P and P.on then return true end
  end
  return false
end

function D.coop() return D.active and in_run() end

------------------------------------------------------------ state sync
-- Each side sends its whole run position ('sy') whenever it changes: run id, ante,
-- round, blind states, boss, phase, deck. The guest follows the host from it:
-- which run to be in (D.reconcile), which boss, which blinds are done (adoption on the
-- blind screen). The host uses the guest's to continue the same saved run after a restart.
function D.new_id() return string.format('%d%04d', os.time(), math.random(0, 9999)) end
function D.run_id() return in_run() and G.GAME.duo and G.GAME.duo.id or nil end

-- Orbital Tag: the hand it levels is rolled per ante and blind when the blind screen is
-- built (create_UIBox_blind_choice), kept in G.GAME.orbital_choices
local function orbital(d)
  local oc = G.GAME.orbital_choices and G.GAME.orbital_choices[G.GAME.round_resets.ante]
  local h = oc and oc[d]
  return h and h:gsub(' ', '_') or '-'
end

function D.send_sync(ph)
  local ir = in_run()
  local rr = ir and G.GAME.round_resets
  local f
  if ir then
    local back = G.GAME.selected_back and G.GAME.selected_back.effect and G.GAME.selected_back.effect.center.key
    f = {'1', tostring(D.run_id() or '-'), ph, rr.ante, G.GAME.round, G.GAME.blind_on_deck or '-',
      rr.blind_states.Small or '-', rr.blind_states.Big or '-', rr.blind_states.Boss or '-',
      rr.blind_choices.Boss or '-', back or '-', G.GAME.stake or 1, G.GAME.challenge or '-',
      rr.blind_tags and rr.blind_tags.Small or '-', rr.blind_tags and rr.blind_tags.Big or '-',
      orbital('Small'), orbital('Big')}
  else
    f = {'0', '-', ph}
  end
  local key = table.concat(f, ':')
  if key == D.sent_sync then return end
  D.sent_sync = key
  D.send({t = 'sy', i = f[1], id = f[2], p = f[3], a = f[4], r = f[5], o = f[6], s = f[7], b = f[8], x = f[9],
    k = f[10], dk = f[11], sk = f[12], ch = f[13], ts = f[14], tb = f[15], os = f[16], ob = f[17]})
end

local function on_sync(m, P)
  local now = love.timer.getTime()
  local H = {inrun = m.i == '1', id = m.id, p = m.p, ante = tonumber(m.a), round = tonumber(m.r), od = m.o,
    s = m.s, b = m.b, x = m.x, k = (m.k and m.k ~= '-') and m.k or nil, dk = m.dk, sk = tonumber(m.sk),
    ch = m.ch, t = now}
  P.sync = H
  -- the partner's skip tags for its blind screen: rolled at cash out (like the boss), so
  -- valid from the shop on
  if H.inrun and (H.p == 'blind' or H.p == 'blind_wait' or H.p == 'shop') then
    local ts = (m.ts and m.ts ~= '-' and G.P_TAGS[m.ts]) and m.ts or nil
    local tb = (m.tb and m.tb ~= '-' and G.P_TAGS[m.tb]) and m.tb or nil
    local function hand(x)
      local h = x and x ~= '-' and x:gsub('_', ' ')
      return (h and G.GAME and G.GAME.hands and G.GAME.hands[h]) and h or nil
    end
    local os_, ob = hand(m.os), hand(m.ob)
    local pt = P.tags
    if not pt or pt.ante ~= H.ante or pt.Small ~= ts or pt.Big ~= tb or pt.oSmall ~= os_ or pt.oBig ~= ob then
      P.tags = {ante = H.ante, Small = ts, Big = tb, oSmall = os_, oBig = ob}
      D.peer_tags_dirty = true
      D.log('PTAGS p=%s ante=%s small=%s big=%s orbital=%s/%s', tostring(P.slot), tostring(H.ante), tostring(ts),
        tostring(tb), tostring(m.os), tostring(m.ob))
    end
  end
  -- guests follow the host only
  if D.role ~= 'guest' or P.slot ~= 1 or not H.inrun then return end
  -- the host's blind states are only stable on its blind screen
  if H.p == 'blind' then
    local hb = D.host_bst
    if not hb or hb.ante ~= H.ante or hb.Small ~= H.s or hb.Big ~= H.b then
      D.host_bst = {ante = H.ante, Small = H.s, Big = H.b, t = now}
    end
  end
  -- the next ante's boss is rolled at cash out: known from the shop on, stale in round/eval
  if H.k and (H.p == 'blind' or H.p == 'blind_wait' or H.p == 'shop') then
    D.host_boss = {ante = H.ante, key = H.k}
  end
end

-- Guest: the host's run position (nil before it arrived).
function D.host_sync()
  local P = D.host_peer()
  return P and P.sync
end

-- Score resync after a reconnect or a continue: each side's own contribution is the
-- truth for the other's "partner" part. q=1 asks for an answer.
function D.send_tot(query)
  if not (D.active and in_run() and G.GAME.facing_blind) then return end
  local r = D.R(G.GAME.round)
  -- only what has been sent as 'sc' already: a hand still counting goes out as its own 'sc'
  -- right after, and counting it here too added it twice on the partner (bot run: the guest
  -- joined the blind late, asked for the total while the host's hand counted: 960 + 960)
  D.send({t = 'tot', r = G.GAME.round, m = num(r.mine), hp = D.playedHere() and 1 or 0, q = query and 1 or 0})
end

-- The game's count of a hand is an 'ease' event on G.GAME.chips whose end value is fixed
-- when the hand is scored (evaluate_play): whatever is written to chips meanwhile is
-- overwritten when it lands. 0.6.2 waited for it with a 20 s cap; a count that took
-- longer (the game paused, a long joker chain) lost the partner's points added after
-- the cap (playtest: own screen 14k, status line 9k + 11k).
local function chips_eases()
  local list = {}
  for _, q in pairs(G.E_MANAGER.queues) do
    for _, ev in ipairs(q) do
      if ev.trigger == 'ease' and not ev.complete and ev.ease and ev.ease.ref_table == G.GAME
        and ev.ease.ref_value == 'chips' then
        list[#list + 1] = ev
      end
    end
  end
  return list
end
D.chips_eases = chips_eases

-- Add to the blind score so that a count still running keeps it.
local function add_chips(delta)
  if delta == 0 then return end
  G.GAME.chips = G.GAME.chips + delta
  -- test: 0.6.2 behaviour (a running count overwrites what was added)
  if D.args.test_old_ease then return end
  for _, ev in ipairs(chips_eases()) do
    ev.ease.end_val = ev.ease.end_val + delta
    if ev.ease.start_time then ev.ease.start_val = ev.ease.start_val + delta end
    D.log('EASE shift %s end=%s', num(delta), num(ev.ease.end_val))
  end
end
D.add_chips = add_chips

-- D.pending_tot[uid]: the latest total each player sent
function D.apply_tot()
  if not D.pending_tot or D.own_easing or not in_run() then return end
  for uid, m in pairs(D.pending_tot) do
    -- a total for a round we are past: drop it; for the round we are just entering: keep
    -- it until we are in it (the answer to our own query arrives while the blind loads)
    if G.GAME.round > tonumber(m.r) then D.pending_tot[uid] = nil; return end
    -- only inside the round itself: facing_blind is still set in the shop, and a total
    -- written there carried into the next round (found by run_restart.ps1: 156 + 120 = 276)
    local s, S = G.STATE, G.STATES
    local in_round = s == S.SELECTING_HAND or s == S.DRAW_TO_HAND or s == S.HAND_PLAYED or s == S.PLAY_TAROT
    if not (in_round and G.GAME.facing_blind and G.GAME.round == tonumber(m.r)) then return end
    D.pending_tot[uid] = nil
    local r = D.R(m.r)
    if r.ended or r.reported then return end
    -- a total from a save without per-player parts: the real ones replace it
    if r.p['?'] then r.p['?'] = nil; r.restored_lump = true end
    local x = D.RP(r, uid)
    local t = tonumber(m.m) or 0
    if t ~= x.theirs or x.pending ~= 0 or r.restored_lump then
      r.restored_lump = nil
      x.theirs, x.pending = t, 0
      add_chips(r.mine + (r.unsent or 0) + D.theirs(r) - G.GAME.chips)
      D.log('TOT r=%s from=%s theirs=%s chips=%s', m.r, uid, num(t), num(G.GAME.chips))
    end
  end
end

function D.handle(m, line)
  if m.t ~= 'hb' and m.t ~= 'view' then D.log('recv %s', line) end
  local uid = m.f
  if not uid or uid == D.uid then return end
  local P = D.peer(uid)
  if m.t == 'hi' then
    -- guest: the host answered
    P.slot, P.on, P.off_since, P.version = 1, true, nil, m.v
    D.slot = tonumber(m.slot) or D.slot
    if m.v ~= D.VERSION then D.toast(string.format(L('ver'), D.VERSION, tostring(m.v))) end
    D.log('HELLO host %s, we are slot %s', uid, tostring(D.slot))
    D.mods_compare(P, m.md)
    local was = D.active
    D.active = true
    if not was then D.toast(L('guest_ok')) end
    D.on_hello(P)
    return
  end
  if m.t == 'full' then
    D.toast(L('game_full'))
    D.log('REFUSED: game full')
    D.stop()
    return
  end
  if m.t == 'ros' then on_roster(m); return end
  if not P.on and D.role == 'guest' then return end
  if m.t=='live' then D.readLive(P,m);return end
  if m.t == 'ph' then
    P.phase, P.round, P.ante, P.od = m.p, tonumber(m.r), tonumber(m.a), m.o
  elseif m.t == 'sy' then
    on_sync(m, P)
  elseif m.t == 'need' then
    D.sent_sync = nil
  elseif m.t == 'rs' then
    D.resend_state()
  elseif m.t == 'tot' then
    D.pending_tot = D.pending_tot or {}
    D.pending_tot[uid] = m
    if m.hp=='1' and tonumber(m.r) then D.RP(D.R(m.r),uid).played=true end
    if m.q == '1' then D.send_tot(false) end
  elseif m.t == 'boss' then
    D.peer_boss(m)
  elseif m.t == 'ante' then
    D.peer_ante(m)
  elseif m.t == 'wish' then
    D.set_wish(uid, m.a, m.d, tonumber(m.r))
    if D.role == 'host' then
      D.wish = D.wishes[uid]
      D.log('WISH a=%s d=%s r=%s from=%s', tostring(m.a), tostring(m.d), tostring(m.r), uid)
    else
      D.log('VOTE peer a=%s d=%s r=%s from=%s', tostring(m.a), tostring(m.d), tostring(m.r), uid)
    end
    pcall(play_sound, 'highlight1', 1.2, 0.6)
  elseif m.t == 'pl' then
    D.RP(D.R(m.r), uid).playing = true
  elseif m.t == 'sc' then
    local x = D.RP(D.R(m.r), uid)
    x.played=true
    x.pending = x.pending + (tonumber(m.a) or 0)
    x.playing = nil
  elseif m.t == 'st' then
    local x = D.RP(D.R(m.r), uid)
    x.status, x.playing = m.s, nil
  elseif m.t == 'sel' or m.t == 'skp' then
    -- blind actions come from the host only
    if P.slot == 1 then D.actions[#D.actions + 1] = m end
  elseif m.t == 'cfg' then
    if P.slot ~= 1 then return end
    D.cfg.diff = tonumber(m.d) or D.cfg.diff
    D.cfg.pad_first = m.pf == 'host' and 'host' or 'guest'
    D.cfg.deck_mode = m.dm == 'own' and 'own' or 'shared'
    D.cfg.host_side = m.hs == 'left' and 'left' or 'right'
    D.cfg.layout = m.ly == 'halves' and 'halves' or 'keep'
    D.cfg.levels = (m.lv == 'off' or m.lv == 'all') and m.lv or 'planets'
    D.cfg.tags = m.tg == 'own' and 'own' or 'both'
    D.cfg.hands = 'own'
    D.cfg.per_player = m.pp == 'on' and 'on' or 'off'
    D.cfg.windows = tonumber(m.w) or D.cfg.windows
    for _, v in ipairs(D.GIVES) do if m.gv == v then D.cfg.give = v end end
    D.cfg.view = m.vw == 'off' and 'off' or 'on'
    D.cfg.bank = m.bk == 'on' and 'on' or 'off'
    D.cfg.buy_for = D.buy_mode(m.bf)
    D.cfg.give_cons = D.buy_mode(m.gc)
    D.noTrades()
    -- windows placed by "Play together" follow a side change
    if D.arranged and D.arranged ~= D.my_place() then D.arrange(D.my_place()) end
  elseif m.t == 'new' then
    D.toast(string.format(L('peer_new_n'), D.peer_name(P)))
  elseif m.t == 'tag' then
    return -- no additional tag from other players
  elseif m.t == 'hv' then
    return -- discoveries are local
  elseif m.t == 'lvl' then
    return -- levels are local
  elseif m.t == 'jk' then
    P.jn, P.jl, P.jok = tonumber(m.n), tonumber(m.l), m.ok == '1'
    P.cn, P.cl = tonumber(m.cn), tonumber(m.cl)
  elseif m.t == 'give' then
    if m.to == D.uid then D.on_give(m, P) end
  elseif m.t == 'givok' or m.t == 'givno' then
    if m.to == D.uid then D.on_give_answer(m, P) end
  elseif m.t == 'bank' then
    D.on_bank(m, P)
  elseif m.t == 'bankt' then
    D.on_bank_total(m, P)
  elseif m.t == 'watch' then
    if m.to == D.uid then D.on_watch(m, P) end
  elseif m.t == 'view' then
    if m.to == D.uid then D.on_view(m, P) end
  end
end

------------------------------------------------------------ phases
local function phase()
  if not (G.STAGE == G.STAGES.RUN and G.GAME) then return 'menu' end
  local s, S = G.STATE, G.STATES
  if s == S.BLIND_SELECT then return G.blind_select and 'blind' or 'blind_wait' end
  if s == S.SHOP or D.is_pack_state(s) then return 'shop' end
  if s == S.ROUND_EVAL or s == S.NEW_ROUND then return 'eval' end
  if s == S.GAME_OVER then return 'over' end
  return 'round'
end
D.phase = phase

-- Partner sits on the blind screen of the same round with the same blind up next.
-- Or the partner is already inside the blind we are about to pick (after a continue or
-- a crash it got there first): picking it joins the partner.
local function ready(P)
  if P.phase == 'blind' and P.round == G.GAME.round and P.od == G.GAME.blind_on_deck then return true end
  return P.phase == 'round' and P.round == G.GAME.round + 1 and P.od == G.GAME.blind_on_deck
end
-- Every connected player is ready (on this blind screen, or already inside the blind).
function D.peer_ready()
  if not D.active then return false end
  for _, P in ipairs(D.others()) do
    if not ready(P) then return false end
  end
  return true
end
local PHASE_WORD = {shop = 'ph_shop', round = 'ph_round', eval = 'ph_eval', menu = 'ph_menu',
  blind_wait = 'ph_blind', blind = 'ph_blind', over = 'ph_over'}
-- Who is not on this blind screen yet, and where: "Not ready: P3 (shop), host (shop)".
-- Host: the players it waits for. Guest: everybody but itself (the host included), so a
-- guest sees why the host doesn't pick.
function D.not_ready_text()
  local parts = {}
  for _, P in ipairs(D.others()) do
    if not ready(P) then
      if D.two_players() and P.phase == 'shop' then return L('peer_shop') end
      parts[#parts + 1] = D.peer_name(P) .. ' (' .. L(PHASE_WORD[P.phase or ''] or 'ph_away') .. ')'
    end
  end
  if #parts == 0 then return L(D.two_players() and 'wait_partner' or 'wait_others') end
  return string.format(L('not_ready'), table.concat(parts, ', '))
end
-- Guest on its blind screen: the others who are not here yet (nil when all are)
function D.others_not_ready()
  for _, P in ipairs(D.others()) do
    if not ready(P) then return D.not_ready_text() end
  end
end
-- some player has lost the run (game over)
function D.peer_over()
  for _, P in ipairs(D.others()) do if P.phase == 'over' then return true end end
  return false
end

------------------------------------------------------------ messages on screen
D.toasts = {}
-- key: a toast with the same key replaces the previous one (Black Hole = 12 level ups)
function D.toast(text, key)
  local until_t = love.timer.getTime() + 3
  for _, t in ipairs(D.toasts) do
    if key and t.key == key then t.text, t.t = text, until_t; D.log('toast %s', text); return end
  end
  D.toasts[#D.toasts + 1] = {text = text, t = until_t, key = key}
  D.log('toast %s', text)
end

function D.release_wait()
  if G and G.CONTROLLER and G.CONTROLLER.locks then G.CONTROLLER.locks.duo_wait = nil end
  D.wait_text = nil
end

------------------------------------------------------------ score hooks
-- Called from evaluate_play (patched): own hand score. The game computes the score
-- here, then plays the card-by-card count. The partner gets it only once our own
-- count has landed in the total (D.flush_score), so both screens show it in that order.
function DUO_on_hand(cur, amt)
  -- counted while the partner is away too: 'tot' hands it over after the reconnect
  if D.role and in_run() then
    local rid = G.GAME.round
    local r = D.R(rid)
    if D.v11 and G.GAME.duo then D.v11.scored(amt) end
    r.best=math.max(r.best or 0,amt)
    r.unsent = (r.unsent or 0) + amt
    -- tell the partner a hand is counting here: it must not close the round on its
    -- own win before these points arrive
    D.send({t = 'pl', r = rid})
    D.own_easing = true
    D.own_target = cur + amt
    D.own_ease_t = love.timer.getTime()
    -- test (-Bank): window 2's first hands earn $3 that lands well after the count
    -- (like a long count with many jokers): it must not be counted twice
    if D.args.test_bank and D.role == 'guest' and D.slot == 2 and rid <= 2 then
      G.E_MANAGER:add_event(Event({trigger = 'after', delay = 5 * (G.SETTINGS.GAMESPEED or 1), func = function() return true end}))
      ease_dollars(3)
      D.log('BOT bank slow r=%d dollars=%s', rid, num(G.GAME.dollars))
    end
    -- test: the host pauses the game while its own hand counts (like opening the menu
    -- mid-count) for longer than 0.6.2's 20 s wait, while the guest keeps scoring
    if D.args.test_pause and D.role == 'host' and rid >= 2 and not D.test_pause and not (D.test_paused or {})[rid] then
      D.test_paused = D.test_paused or {}
      D.test_paused[rid] = true
      -- next frame: an event created while paused runs anyway (created_on_pause), the
      -- count event is created right after this returns
      D.test_pause_next = {r = rid, target = cur + amt}
    end
  end
  return cur + amt
end

-- Called from update_hand_played (patched): end the round now?
-- Returns 'wait' to run it again next frame.
D.WIN_GRACE = 1.0
function D.usingCard()
  local locks=G.CONTROLLER and G.CONTROLLER.locks
  return G.STATE==G.STATES.PLAY_TAROT or G.TAROT_INTERRUPT or (locks and locks.use) or D.pack_open or D.is_pack_state(G.STATE) or (D.useGuard and D.useGuard==G.GAME and D.busy and D.busy())
end
function D.playedHere()
  return (G.GAME.current_round.hands_played or 0)>0
end
function D.duoReady(r)
  if not D.playedHere() then return false end
  for _,p in ipairs(D.others(true)) do
    local x=r.p[p.uid]
    if not (x and (x.played or x.status=='done' or x.status=='out')) then return false end
  end
  return true
end
function DUO_hp_end()
  if D.coop() and D.usingCard() then return 'wait' end
  if G.GAME.chips - G.GAME.blind.chips >= 0 then
    if D.coop() then
      local rid = G.GAME.round
      local r = D.R(rid)
      -- Let round_update wait for the other player without locking their Play button.
      if not D.duoReady(r) then return false end
      -- won, but the partner's hand is still counting: wait for its points
      -- (round_update ends the round once the partner reports its status)
      if D.anyone_playing(r) then return false end
      -- a partner who pressed Play before our points reached it sends 'pl' that is
      -- still on its way: hold the win until our points went out (flush) and a reply
      -- could have come back. With fast scoring (Fast Score, Handy, Talisman) the round
      -- closed before it arrived (found with Fast Score: host 388 vs guest 416).
      local someone = false
      for _, P in ipairs(D.others()) do
        local x = r.p[P.uid]
        if P.on and P.phase == 'round' and P.round == rid and not (x and x.status) then someone = true end
      end
      if someone then
        local now = love.timer.getTime()
        if r.unsent ~= nil or not r.flush_t or now - r.flush_t < D.WIN_GRACE then
          r.grace_since = r.grace_since or now
          -- never hang: 10 s at most (the count of our own hand may stall in a pause)
          if now - r.grace_since < 10 then return 'wait' end
        end
        if r.grace_since and not r.grace_logged then
          r.grace_logged = true
          D.log('GRACE r=%d waited %.2f s', rid, now - r.grace_since)
        end
      end
    end
    return true
  end
  if G.GAME.current_round.hands_left < 1 then
    -- wait in SELECTING_HAND for the partner, also while it is disconnected: round_update
    -- ends the round with it, or D.update after 90 s alone
    if D.role and in_run() then return false end
    return true
  end
  return false
end

-- Called from update_selecting_hand (patched): deck is empty.
function DUO_deck_out_ok()
  if D.role and in_run() and (D.coop() or G.GAME.chips - G.GAME.blind.chips < 0) then
    D.R(G.GAME.round).deck_out = true
    return false
  end
  return true
end

------------------------------------------------------------ hand levels
-- Vanilla level_up_hand stays entirely local. Never grant a second tag.
function D.useHostTag(d)
  if D.role~='guest' or D.building_copy or not D.coop() then return end
  local host=D.host_peer()
  local pt=host and host.tags
  local g=G.GAME
  local rr=g.round_resets
  if not (pt and pt.ante==rr.ante and (d=='Small' or d=='Big') and pt[d] and G.P_TAGS[pt[d]]) then return end
  local hand=pt['o'..d]
  if pt[d]=='tag_orbital' and not (hand and g.hands[hand]) then return end
  rr.blind_tags=rr.blind_tags or {}
  rr.blind_tags[d]=pt[d]
  if pt[d]=='tag_orbital' then
    g.orbital_choices=g.orbital_choices or {}
    g.orbital_choices[rr.ante]=g.orbital_choices[rr.ante] or {}
    g.orbital_choices[rr.ante][d]=hand
  end
  return pt[d],hand
end

local function tags_busy()
  for _, t in ipairs(G.GAME.tags or {}) do
    if G.CONTROLLER.locks[t.ID] then return true end
  end
  return false
end

-- Run the game's new_blind_choice loop for tags the partner gave us, once our blind
-- screen is up and idle (no pack opening, no tag animating).
-- Detector: a booster opening while the previous one has not been closed yet is the
-- two-packs-at-once bug. (A pack tag firing right after the previous pack closed is the
-- game's normal queue, see end_consumeable.) Logged as ERR so the test checker fails on it.
-- Check the action as well as the UI. A queued click can outlive the round.
function D.blockLateUse(c)
  if not (D.role and c and c.ability and c.ability.consumeable) then return false end
  local S=G.STATES
  if G.STATE==S.NEW_ROUND or G.STATE==S.ROUND_EVAL then return true end
  local r=G.GAME and D.rounds and D.rounds[G.GAME.round]
  return G.STATE==S.SELECTING_HAND and r and (r.ended or r.reported)
end
local oldCanUse=G.FUNCS.can_use_consumeable
G.FUNCS.can_use_consumeable=function(e)
  if D.blockLateUse(e.config.ref_table) then
    e.config.button=nil
    e.config.colour=G.C.UI.BACKGROUND_INACTIVE
    return
  end
  return oldCanUse(e)
end
local orig_use_card = G.FUNCS.use_card
G.FUNCS.use_card = function(e, ...)
  local c = e and e.config and e.config.ref_table
  if D.blockLateUse(c) then
    e.disable_button=nil
    e.config.button=nil
    D.log('Skipped late consumable click during payout')
    return
  end
  if D.role and type(c)=='table' and c.ability and c.ability.consumeable then D.useGuard=G.GAME end
  if type(c) == 'table' and c.ability and c.ability.set == 'Booster' then
    if D.pack_open then
      D.log('ERR two packs at once: %s while %s is still open (state=%s)', tostring(c.ability.name),
        tostring(D.pack_open), tostring(G.STATE))
    end
    D.pack_open = c.ability.name
  end
  return orig_use_card(e, ...)
end
local orig_end_consumeable = G.FUNCS.end_consumeable
G.FUNCS.end_consumeable = function(...)
  D.pack_open = nil
  D.useGuard=nil
  return orig_end_consumeable(...)
end

function D.run_pending_nbc()
  if not D.nbc_pending then return end
  if not (G.STATE == G.STATES.BLIND_SELECT and G.STATE_COMPLETE and G.blind_select) then return end
  if G.CONTROLLER.locks.skip_blind or G.screenwipe or D.busy() or tags_busy() then return end
  -- the guest is about to follow the host's skip: that skip runs the same loop for every
  -- tag, the partner's first (it was added first), so leave it to the skip
  if D.guest_skip_pending() then return end
  D.nbc_pending = nil
  for i = 1, #G.GAME.tags do
    if G.GAME.tags[i]:apply_to_run({type = 'new_blind_choice'}) then
      D.log('NBC fired %s', tostring(G.GAME.tags[i].key))
      break
    end
  end
end

------------------------------------------------------------ secret hands
-- The base game's local played count decides planet eligibility.
function DUO_hand_known() return false end
function D.localSecrets(old)
  for _,key in ipairs({'Five of a Kind','Flush House','Flush Five'}) do
    local h=G.GAME.hands and G.GAME.hands[key]
    if h and old and old[key] and h.played==0 then h.visible=false end
  end
  D.peer_known={}
end

------------------------------------------------------------ blind target
local function blind_key(proto)
  for k, v in pairs(G.P_BLINDS) do if v == proto then return k end end
end

function D.shared_target(key)
  local proto = G.P_BLINDS[key]
  local base = get_blind_amount(G.GAME.round_resets.ante) * proto.mult * G.GAME.starting_params.ante_scaling
  -- optional: the target also grows with the number of players
  local n = D.cfg.per_player == 'on' and D.player_count() or 1
  return math.floor(base * (D.cfg.diff or 1) * n)
end

local orig_set_blind = Blind.set_blind
function Blind:set_blind(blind, reset, silent)
  orig_set_blind(self, blind, reset, silent)
  if blind and not reset and D.coop() and D.next_target then
    self.chips = D.next_target
    self.chip_text = number_format(self.chips)
    D.R(G.GAME.round).target = self.chips
    D.log('target r=%d chips=%s dollars=%s', G.GAME.round, num(self.chips), num(G.GAME.dollars))
    D.next_target = nil
    -- if the partner is already in this blind (we joined it late), ask for its score
    D.want_tot = true
  end
end

------------------------------------------------------------ blind select
-- The select and skip buttons are one_press: a click disables them for good.
-- When co-op refuses the click, turn the button back on.
local function refuse(e, text, what)
  if e then e.disable_button = nil end
  D.toast(text)
  D.log('BLOCKED %s', what)
end

-- Depth-first search of a UIBox's element tree.
function D.find_uie(node, pred)
  if not node then return nil end
  if pred(node) then return node end
  for _, c in ipairs(node.children or {}) do
    local r = D.find_uie(c, pred)
    if r then return r end
  end
end

-- Guest pressed select/skip: the host decides, but everybody sees what each guest wants
-- (flags over the buttons on every blind screen, and a line in the status bar).
local function send_wish(a, d)
  D.send({t = 'wish', a = a, d = d or '-', r = G.GAME.round})
  D.set_wish(D.uid, a, d or '-', G.GAME.round)
end

-- D.wishes[uid] = {a = 'sel'|'skip', d = 'Small'|'Big'|'Boss', r = round}. A wish lasts
-- until that blind is played or skipped (0.7.0 dropped it after 30 s, and the host in the
-- shop often never saw it).
function D.set_wish(uid, a, d, r)
  D.wishes = D.wishes or {}
  local old = D.wishes[uid]
  D.wishes[uid] = {a = a, d = d, r = r, t = love.timer.getTime(), uid = uid}
  if not old or old.a ~= a or old.d ~= d or old.r ~= r then D.votes_dirty = true end
end
function D.wish_valid(w)
  if not (w and in_run() and w.r == G.GAME.round) then return false end
  local st = G.GAME.round_resets.blind_states[w.d]
  return st ~= nil and st ~= 'Skipped' and st ~= 'Defeated'
end
-- the players who want action a on blind d, in slot order
function D.voters(a, d)
  local list = {}
  for uid, w in pairs(D.wishes or {}) do
    if w.a == a and w.d == d and D.wish_valid(w) then
      local P = uid == D.uid and {slot = D.slot or 1, me = true} or D.peers[uid]
      if P and (P.me or P.on) then list[#list + 1] = P end
    end
  end
  table.sort(list, function(x, y) return (x.slot or 9) < (y.slot or 9) end)
  return list
end

local orig_select_blind = G.FUNCS.select_blind
G.FUNCS.select_blind = function(e)
  if D.coop() then
    if D.role == 'guest' and not D.net_action then
      local key = e and e.config and blind_key(e.config.ref_table)
      send_wish('sel', key == 'bl_small' and 'Small' or key == 'bl_big' and 'Big' or key and 'Boss' or G.GAME.blind_on_deck)
      return refuse(e, L('wish_sent'), 'sel')
    end
    if D.role == 'host' then
      if not D.peer_ready() then
        return refuse(e, D.not_ready_text(), 'sel')
      end
      local key = blind_key(e.config.ref_table)
      local d = key == 'bl_small' and 'Small' or key == 'bl_big' and 'Big' or 'Boss'
      local target = D.shared_target(key)
      D.next_target = target
      D.send({t = 'sel', d = d, k = key, g = num(target), n = G.GAME.round_resets.ante, rr = G.GAME.round + 1})
      D.log('SEL r=%d d=%s k=%s g=%s', G.GAME.round + 1, d, key, num(target))
    end
  end
  return orig_select_blind(e)
end

local orig_skip_blind = G.FUNCS.skip_blind
G.FUNCS.skip_blind = function(e)
  if D.coop() then
    if D.role == 'guest' and not D.net_action then
      send_wish('skip', G.GAME.blind_on_deck)
      return refuse(e, L('wish_sent'), 'skip')
    end
    if D.role == 'host' then
      if not D.peer_ready() then
        return refuse(e, D.not_ready_text(), 'skip')
      end
      -- the guest follows the resulting blind states (sent from D.update)
      D.log('SKIP r=%d d=%s', G.GAME.round, G.GAME.blind_on_deck)
    end
    if D.role=='guest' then
      local d=G.GAME.blind_on_deck
      local key,hand=D.useHostTag(d)
      local node=e and e.UIBox and e.UIBox:get_UIE_by_ID('tag_container')
      if not (key and node and node.config) then return end
      local tag=node.config.ref_table
      if not tag or tag.key~=key then tag=Tag(key,nil,d);node.config.ref_table=tag end
      if key=='tag_orbital' then tag.ability.orbital_hand=hand end
    end
  end
  return orig_skip_blind(e)
end

-- Boss rerolls (Director's Cut / Retcon button, Boss Tag) are allowed on both sides:
-- whoever rerolls pays (vanilla) and picks the boss; the new key goes to the partner
-- ('boss'), who takes it for free. Both always face the same boss: it sets the target
-- and the rules of the blind.
local orig_reroll_boss = G.FUNCS.reroll_boss
G.FUNCS.reroll_boss = function(e)
  if D.coop() and not D.net_action then
    D.reroll_watch = {old = G.GAME.round_resets.blind_choices.Boss, t = love.timer.getTime(),
      tag = G.from_boss_tag and true or false}
    D.log('REROLL start old=%s tag=%s', tostring(D.reroll_watch.old), tostring(D.reroll_watch.tag))
  end
  return orig_reroll_boss(e)
end

-- Hieroglyph / Petroglyph (-1 ante): the ante is shared, both go back. Before 0.6.3 the
-- buyer went back alone and the blind screen alignment ("furthest along wins") moved it
-- forward again: the voucher cost a hand or discard for nothing. Now the buyer pays
-- (vanilla: money and -1 hand or discard) and the partner's ante follows for free.
local orig_card_apply = Card.apply_to_run
function Card:apply_to_run(center)
  local name = center and center.name or self and self.ability and self.ability.name
  local extra = center and center.config and center.config.extra or self and self.ability and self.ability.extra
  local before = in_run() and G.GAME.round_resets.ante
  orig_card_apply(self, center)
  if (name == 'Hieroglyph' or name == 'Petroglyph') and D.coop() and not D.from_peer and tonumber(extra) then
    D.send({t = 'ante', d = -extra, n = before})
    D.log('ANTE own %s %d -> %d', name, before, before - extra)
  end
end

function D.peer_ante(m)
  local d, from = tonumber(m.d), tonumber(m.n)
  if not (in_run() and d and from) then return end
  local rr = G.GAME.round_resets
  if rr.ante ~= from then
    D.log('ANTE peer %s ignored: from %s, ours %d', tostring(d), tostring(from), rr.ante); return
  end
  -- what the voucher does to the ante, without its hand / discard cost
  D.from_peer = true
  ease_ante(d)
  D.from_peer = false
  rr.blind_ante = (rr.blind_ante or rr.ante) + d
  D.log('ANTE peer %d -> %d', from, from + d)
  D.ante_peer_seen = true
  -- the blind screen shows the ante's blind sizes: redraw it once the ante changed
  G.E_MANAGER:add_event(Event({func = function()
    if G.STATE == G.STATES.BLIND_SELECT and G.blind_select then D.rebuild_blind_select() end
    return true
  end}))
  D.toast(string.format(L('peer_ante'), from + d), 'ante')
end

-- Our reroll has finished (the game sets the new boss in an event and then releases
-- its boss_reroll lock): tell the partner.
function D.reroll_update()
  local w = D.reroll_watch
  if not w then return end
  local now = love.timer.getTime()
  local key = G.GAME.round_resets.blind_choices.Boss
  if G.CONTROLLER.locks.boss_reroll or (key == w.old and now - w.t < 3) then return end
  D.reroll_watch = nil
  D.boss_override = {key = key, t = now}
  D.send({t = 'boss', k = key, n = G.GAME.round_resets.ante})
  D.log('REROLL own %s -> %s dollars=%s', tostring(w.old), tostring(key), tostring(G.GAME.dollars))
end

-- Guest: build the blind select screen only once the host's boss is known.
local function set_guest_boss(key)
  local rr = G.GAME.round_resets
  local old = rr.blind_choices.Boss
  if old == key then return end
  if old and G.GAME.bosses_used[old] and G.GAME.bosses_used[old] > 0 then
    G.GAME.bosses_used[old] = G.GAME.bosses_used[old] - 1
  end
  G.GAME.bosses_used[key] = (G.GAME.bosses_used[key] or 0) + 1
  rr.blind_choices.Boss = key
  D.log('guest boss %s -> %s', tostring(old), key)
end

-- The partner rerolled the boss: take the same one, without cost or reroll animation.
-- On the blind screen redraw it at once; elsewhere (shop) it shows when we get there.
function D.peer_boss(m)
  if not (in_run() and m.k and G.P_BLINDS[m.k]) then return end
  if tonumber(m.n) ~= G.GAME.round_resets.ante then
    D.log('BOSS peer %s ignored: ante %s, ours %d', m.k, tostring(m.n), G.GAME.round_resets.ante); return
  end
  local old = G.GAME.round_resets.blind_choices.Boss
  D.boss_override = {key = m.k, t = love.timer.getTime()}
  D.reroll_watch = nil
  if old == m.k then D.log('BOSS peer %s (already ours)', m.k); return end
  set_guest_boss(m.k)
  D.log('BOSS peer %s -> %s', tostring(old), m.k)
  if D.role == 'guest' then D.host_boss = {ante = G.GAME.round_resets.ante, key = m.k} end
  if G.STATE == G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locks.boss_reroll then
    D.rebuild_blind_select()
  else
    D.boss_redraw = true
  end
  local ok, name = pcall(localize, {type = 'name_text', set = 'Blind', key = m.k})
  D.toast(string.format(L('peer_boss'), ok and name or m.k), 'boss')
end

-- Guest: use the host's boss for this ante when it is known. If it isn't yet, ask for
-- it and wait at most a second, then show the blinds with our own boss; the blind
-- screen adoption below swaps in the host's boss as soon as it arrives.
local orig_update_blind_select = Game.update_blind_select
function Game:update_blind_select(dt)
  if D.coop() and D.role == 'guest' and not G.STATE_COMPLETE then
    local hb = D.host_boss
    local ante = G.GAME.round_resets.ante
    if hb and hb.ante == ante then
      if D.blind_wait then D.log('BLINDWAIT off ante=%d', ante) end
      D.blind_wait = nil
      set_guest_boss(hb.key)
    else
      local now = love.timer.getTime()
      if not D.blind_wait then
        D.blind_wait = now
        D.log('BLINDWAIT on ante=%d', ante)
        D.send({t = 'need'})
      end
      if now - D.blind_wait < 1 then
        if self.buttons then self.buttons:remove(); self.buttons = nil end
        if self.shop then self.shop:remove(); self.shop = nil end
        return
      end
      D.log('BLINDWAIT off ante=%d own boss', ante)
      D.blind_wait = nil
    end
  end
  return orig_update_blind_select(self, dt)
end

-- Rebuild the blind screen in place from the current blind states (the same UIBox the
-- game builds in update_blind_select; create_UIBox_blind_select also recomputes
-- blind_on_deck from the states).
function D.rebuild_blind_select()
  if not G.blind_select then return end
  G.blind_select:remove(); G.blind_select = nil
  if G.blind_prompt_box then G.blind_prompt_box:remove(); G.blind_prompt_box = nil end
  G.blind_select = UIBox{
    definition = create_UIBox_blind_select(),
    config = {align = 'bmi', offset = {x = 0, y = G.ROOM.T.y + 29}, major = G.hand, bond = 'Weak'}
  }
  G.blind_select.alignment.offset.y = 0.8 - (G.hand.T.y - G.jokers.T.y) + G.blind_select.T.h
  G.blind_select.alignment.offset.x = 0
end

-- The partner's skip tag under ours on the blind screen (playtest: a friend playing over
-- Parsec sees only its own window and could not tell whether skipping is worth it).
-- Smaller, with a label; hovering it shows the tag's text as for our own.
local orig_blind_tag = create_UIBox_blind_tag
function create_UIBox_blind_tag(blind_choice, run_info)
  D.useHostTag(blind_choice)
  local node = orig_blind_tag(blind_choice, run_info)
  if not (node and not run_info and D.coop()) or D.building_copy then return node end
  local okf, flags = pcall(D.vote_flags, 'skip', blind_choice)
  if not okf then D.log('ERR vote flags %s', tostring(flags)) end
  if okf and flags then node.nodes[#node.nodes + 1] = flags end
  return node
end

-- Vote flags: one small coloured flag per player who wants this, over the Select button
-- of that blind and next to its Skip button. Every player sees every vote.
D.PLAYER_COLOURS = {G.C.BLUE, G.C.RED, G.C.GREEN, G.C.GOLD}
local function vote_flags(a, d)
  local list = D.voters(a, d)
  if #list > 0 then D.log('VOTES ui a=%s d=%s n=%d', a, tostring(d), #list) end
  if #list == 0 then return nil end
  local chips = {}
  for _, P in ipairs(list) do
    local label = P.me and L('you') or (P.slot == 1 and L('host_name')) or ('P' .. tostring(P.slot))
    chips[#chips + 1] = {n = G.UIT.C, config = {align = 'cm', padding = 0.07, r = 0.1, minw = 0.7,
      colour = D.PLAYER_COLOURS[P.slot or 4] or G.C.GOLD, emboss = 0.05}, nodes = {
      {n = G.UIT.T, config = {text = label, scale = 0.38, colour = G.C.WHITE, shadow = true}}}}
    chips[#chips + 1] = {n = G.UIT.B, config = {w = 0.08, h = 0.1}}
  end
  return {n = G.UIT.R, config = {align = 'cm', padding = 0.02}, nodes = chips}
end
D.vote_flags = vote_flags

-- Replace only the displayed vanilla amount. Gameplay still sets the target once.
function D.previewGoal(root,btype)
  if not D.coop() then return end
  local rr=G.GAME.round_resets
  local key=rr.blind_choices[btype or 'Small']
  local proto=G.P_BLINDS[key]
  if not proto then return end
  local base=get_blind_amount(rr.blind_ante or rr.ante)*proto.mult*G.GAME.starting_params.ante_scaling
  local before=tostring(number_format(base))
  local target=D.shared_target(key)
  local function visit(node)
    if type(node)~='table' then return end
    local c=node.config
    if node.n==G.UIT.T and c and c.text and tostring(c.text)==before then
      c.text=number_format(target)
      c.scale=score_number_scale(0.9,target)
      return true
    end
    for _,child in pairs(node.nodes or {}) do
      if visit(child) then return true end
    end
  end
  return visit(root)
end
local orig_blind_choice = create_UIBox_blind_choice
function create_UIBox_blind_choice(btype, run_info)
  local t = orig_blind_choice(btype, run_info)
  D.previewGoal(t,btype)
  if run_info or not D.coop() or D.building_copy then return t end
  local ok, err = pcall(function()
    local flags = vote_flags('sel', btype)
    if not flags then return end
    -- the row holding the select button: put the flags in front of it
    local function find(node, parent, idx)
      if type(node) ~= 'table' then return end
      if node.config and node.config.id == 'select_blind_button' then return parent, idx end
      for i, c in ipairs(node.nodes or {}) do
        local p, j = find(c, node, i)
        if p then return p, j end
      end
    end
    local parent, idx = find(t)
    if parent then table.insert(parent.nodes, idx, flags) end
  end)
  if not ok then D.log('ERR vote flags %s', tostring(err)) end
  return t
end

-- The partner's tags arrived or changed while our blind screen is up: redraw it once it
-- is quiet.
local function peer_tags_update()
  if D.votes_dirty then D.votes_dirty = nil; D.peer_tags_dirty = true end
  -- A pack opened on the blind screen (skip tags): the game comes back to the blind
  -- screen it built before the pack, without votes or tags that came meanwhile
  -- (playtest 0.7.1: nobody saw the votes after their pack). Redraw it once we are back.
  local S = G.STATES
  local s = G.STATE
  local in_pack = D.is_pack_state(s)
  if in_pack and G.blind_select then D.peer_tags_dirty = true end
  if not D.peer_tags_dirty then return end
  if not (G.STATE == G.STATES.BLIND_SELECT and G.blind_select) then
    -- not on the blind screen (shop, round): it is built with the current tags when we
    -- get there; in a pack the old screen comes back, so keep the redraw for then
    if G.STATE ~= G.STATES.BLIND_SELECT and not in_pack then D.peer_tags_dirty = nil end
    return
  end
  local locks = G.CONTROLLER.locks
  if not (G.STATE_COMPLETE and G.blind_prompt_box) or locks.skip_blind or locks.boss_reroll or G.screenwipe
    or #D.actions > 0 or D.busy() then return end
  D.peer_tags_dirty = nil
  D.log('PTAGS redraw')
  D.rebuild_blind_select()
end
D.peer_tags_update = peer_tags_update

-- Blind screen alignment (both sides). Whoever is further along is right: the one
-- behind takes the other's ante, round, blind states and boss and redraws its blind
-- screen. If the partner is already inside a blind, we take the position just before
-- it and go into the same blind, so the two play it together (scores then merge
-- through 'tot'). Nobody is ever moved backwards. With equal progress the host's boss
-- counts (a boss reroll on the host).
-- Lines the two up after a continue from saves made at different moments, a crash of
-- one window, or a lost message. Skips get 3 s to sync first so they still hand out
-- their tags.
local function progress(round, st)
  local n = 0
  for _, d in ipairs({'Small', 'Big', 'Boss'}) do if st[d] == 'Skipped' then n = n + 1 end end
  return (round or 0) * 4 + n
end
-- 'Select' and 'Upcoming' both mean "still to play"; the game marks the next one Select
-- when it draws the screen
local function open(s) return (s == 'Select' or s == 'Upcoming') and 'open' or s end

-- Whose position to line up with: a guest follows the host; the host looks at the
-- player furthest along (in the same run).
local function align_target()
  if D.role == 'guest' then return D.host_sync() end
  local my_id = D.run_id()
  local best, bp
  for _, P in ipairs(D.others()) do
    local H = P.sync
    if H and H.inrun and H.id == my_id and H.ante and H.round then
      local p = H.ante * 1000 + progress(H.round, {Small = H.s, Big = H.b, Boss = H.x})
      if not best or p > bp then best, bp = H, p end
    end
  end
  return best
end

local function align_blinds()
  local H = align_target()
  local my_id = D.run_id()
  if not (H and H.inrun and my_id and H.id == my_id and H.ante and H.round) then D.mismatch_since = nil; return end
  if not (H.p == 'blind' or H.p == 'round' or H.p == 'shop') then D.mismatch_since = nil; return end
  if not (G.STATE == G.STATES.BLIND_SELECT and G.STATE_COMPLETE and G.blind_select and G.blind_prompt_box) then
    D.mismatch_since = nil; return
  end
  local locks = G.CONTROLLER.locks
  if locks.skip_blind or locks.boss_reroll or G.screenwipe or #D.actions > 0 or D.busy() then return end
  local rr = G.GAME.round_resets
  local st = rr.blind_states
  -- the partner's position as a blind screen: inside a blind = that blind still to pick
  local T = {ante = H.ante, round = H.round, Small = H.s, Big = H.b, Boss = H.x, boss = H.k}
  local join
  if H.p == 'round' then
    for _, d in ipairs({'Small', 'Big', 'Boss'}) do
      if T[d] == 'Current' then T[d] = 'Select'; join = d end
    end
    T.round = H.round - 1
  end
  local now = love.timer.getTime()
  local same = T.ante == rr.ante and T.round == G.GAME.round and open(T.Small) == open(st.Small)
    and open(T.Big) == open(st.Big) and open(T.Boss) == open(st.Boss)
  if same then
    D.mismatch_since = nil
    -- a reroll just happened on either side: the partner's position may still carry the
    -- old boss for a moment, don't take it back
    local fresh = D.boss_override and now - D.boss_override.t < 5 and D.boss_override.key == rr.blind_choices.Boss
    if D.role == 'guest' and H.p == 'blind' and T.boss and T.boss ~= rr.blind_choices.Boss and not fresh then
      D.log('ADOPT boss %s->%s', tostring(rr.blind_choices.Boss), T.boss)
      set_guest_boss(T.boss)
      D.rebuild_blind_select()
      return
    end
    if join and (not D.join_t or now - D.join_t > 3) then
      -- the partner already plays the blind we are about to pick: go in with it
      D.join_t = now
      if T.boss and join == 'Boss' then set_guest_boss(T.boss) end
      local key = join == 'Small' and 'bl_small' or join == 'Big' and 'bl_big' or rr.blind_choices.Boss
      D.log('JOIN %s r=%d (partner already in it)', join, G.GAME.round + 1)
      G.GAME.blind_on_deck = join
      if D.role == 'guest' then
        D.actions[#D.actions + 1] = {t = 'sel', d = join, k = key, g = num(D.shared_target(key)), rr = G.GAME.round + 1}
      else
        G.FUNCS.select_blind(D.blind_button(key))
      end
    end
    return
  end
  -- partner behind (or level): it catches up to us, we don't move back
  if T.ante < rr.ante or (T.ante == rr.ante and progress(T.round, T) <= progress(G.GAME.round, st)) then
    D.mismatch_since = nil; return
  end
  D.mismatch_since = D.mismatch_since or now
  if now - D.mismatch_since < 3 then return end
  D.mismatch_since = nil
  D.log('ADOPT ante %s->%s round %s->%s states %s/%s/%s->%s/%s/%s boss %s->%s (partner %s)', tostring(rr.ante),
    tostring(T.ante), tostring(G.GAME.round), tostring(T.round), tostring(st.Small), tostring(st.Big), tostring(st.Boss),
    tostring(T.Small), tostring(T.Big), tostring(T.Boss), tostring(rr.blind_choices.Boss), tostring(T.boss), H.p)
  if T.ante ~= rr.ante then
    rr.ante, rr.blind_ante = T.ante, T.ante
    rr.blind_tags.Small, rr.blind_tags.Big = get_next_tag_key(), get_next_tag_key()
  end
  G.GAME.round = T.round
  local function keep(s) return s == 'Select' and 'Upcoming' or s end
  st.Small, st.Big, st.Boss = keep(T.Small), keep(T.Big), keep(T.Boss)
  if T.boss then set_guest_boss(T.boss) end
  D.rebuild_blind_select()
end

-- Guest: skip whatever the host has skipped on this ante and we have not.
-- State based, so a missed or garbled message heals itself.
-- Guest: the host has skipped a blind on this ante that we have not skipped yet.
function D.guest_skip_pending()
  local hs = D.host_bst
  if D.role ~= 'guest' or not hs or hs.ante ~= G.GAME.round_resets.ante then return false end
  local states = G.GAME.round_resets.blind_states
  for _, d in ipairs({'Small', 'Big'}) do
    if hs[d] == 'Skipped' and states[d] ~= 'Skipped' and states[d] ~= 'Defeated' then return true end
  end
  return false
end

local function guest_skip_sync()
  local hs = D.host_bst
  if not hs or hs.ante ~= G.GAME.round_resets.ante then return false end
  -- test hook: pretend the skip arrived late
  if D.args.test_lag and love.timer.getTime() < hs.t + D.args.test_lag then return false end
  local states = G.GAME.round_resets.blind_states
  for _, d in ipairs({'Small', 'Big'}) do
    if hs[d] == 'Skipped' and states[d] ~= 'Skipped' and states[d] ~= 'Defeated' then
      local box = G.blind_select_opts and G.blind_select_opts[string.lower(d)]
      D.log('SKIP r=%d d=%s', G.GAME.round, d)
      G.GAME.blind_on_deck = d
      D.net_action = true
      if box then pcall(G.FUNCS.skip_blind, {UIBox = box}) end
      D.net_action = false
      return true
    end
  end
  return false
end

-- Guest: run the host's blind actions in order, one per safe moment.
local function guest_actions()
  local locks = G.CONTROLLER.locks
  if not (G.STATE == G.STATES.BLIND_SELECT and G.blind_select and G.blind_prompt_box) then return end
  if locks.skip_blind or locks.boss_reroll or G.screenwipe then return end
  -- a tag may be opening a pack right now (its 'yep' animation runs on the blind screen,
  -- the pack state comes after): skipping then fires our own pack tag on top of it
  -- (two packs at once; found with the partner's Charm Tag arriving 0.4 s before our skip)
  if D.busy() or tags_busy() then return end
  if guest_skip_sync() then return end
  if #D.actions == 0 then return end
  local m = table.remove(D.actions, 1)
  -- a select for a round we are already past (we got into that blind first, or the
  -- message is from before a continue): drop it
  if m.t == 'sel' and m.rr and G.GAME.round >= tonumber(m.rr) then
    D.log('DROP sel r=%s d=%s (we are at round %d)', tostring(m.rr), tostring(m.d), G.GAME.round)
    return
  end
  G.GAME.blind_on_deck = m.d
  D.net_action = true
  if m.t == 'sel' then
    if m.d == 'Boss' then
      -- the boss we face vs the host's: they must already be the same here
      D.log('SELBOSS own=%s host=%s', tostring(G.GAME.round_resets.blind_choices.Boss), tostring(m.k))
      set_guest_boss(m.k)
    end
    D.next_target = tonumber(m.g)
    D.log('SEL r=%d d=%s k=%s g=%s', G.GAME.round + 1, m.d, m.k, m.g)
    pcall(G.FUNCS.select_blind, D.blind_button(m.k))
  elseif m.t == 'skp' then
    local box = G.blind_select_opts and G.blind_select_opts[string.lower(m.d)]
    D.log('SKIP r=%d d=%s', G.GAME.round, m.d)
    if box then pcall(G.FUNCS.skip_blind, {UIBox = box}) end
  end
  D.net_action = false
end

------------------------------------------------------------ give jokers
-- Transfers are unavailable in this ruleset, including with older peers.
D.GIVES={'off'}
function D.buy_mode() return 'off' end
function D.give_block() return 'give_off' end
function D.give() return false end
function D.on_give(m)
  D.send({t='givno', to=m.f, id=m.id, w='give_off'})
end
function D.on_give_answer() end

------------------------------------------------------------ shared bank
-- cfg.bank = 'on': every player's money is one shared amount. Nothing in the game's
-- rules changes: each player still earns their blind reward, hands, interest (on the
-- shared amount) and pays for what they buy; every change of any player goes to the
-- others ('bank', d = change), so all see the same number. The host's amount is the
-- truth: when nobody's money has moved for 3 s, the host sends its total ('bankt') and
-- a player whose number differs (a lost message, a restart) takes it.
-- Money from a played hand: the game calls ease_dollars for all of it when the hand is
-- evaluated, but each amount lands only when its event runs during the count. Those
-- amounts are 'on the way' (ev.duo_bank): the host does not send its total and nobody
-- takes the host's total while any are queued (a long count with many jokers took over
-- 3 s, the host sent a total without them, the guest took it, then the queued amounts
-- were added on top: the guest's money kept jumping up and back to the host's).
local orig_ease_dollars = ease_dollars
function ease_dollars(mod, instant)
  local q = G.E_MANAGER and G.E_MANAGER.queues and G.E_MANAGER.queues.base
  local n0 = q and #q or 0
  orig_ease_dollars(mod, instant)
  if not instant and q then
    local ev = q[#q]
    if #q > n0 and ev and not ev.complete then ev.duo_bank = tonumber(mod) or 0 end
  end
  mod = tonumber(mod) or 0
  if D.v11 then D.v11.spent(mod) end
  if D.cfg.bank == 'on' and D.coop() and not D.bank_from_peer and mod ~= 0 then
    D.send({t = 'bank', d = num(mod)})
    D.bank_t = love.timer.getTime()
    D.log('BANK own %s', num(mod))
  end
end

function D.on_bank(m, P)
  if D.cfg.bank ~= 'on' or not in_run() then return end
  local d = tonumber(m.d) or 0
  D.bank_from_peer = true
  -- at once: queued behind our own count it would land seconds later
  pcall(ease_dollars, d, true)
  D.bank_from_peer = nil
  D.bank_t = love.timer.getTime()
  D.log('BANK peer %s from=%s', num(d), tostring(P.slot))
end

-- own money changes still queued (see ease_dollars above)
function D.bank_pending()
  local n = 0
  for _, q in pairs(G.E_MANAGER.queues) do
    for _, ev in ipairs(q) do
      if ev.duo_bank and not ev.complete then n = n + ev.duo_bank end
    end
  end
  return n
end

function D.on_bank_total(m, P)
  if D.cfg.bank ~= 'on' or not in_run() or P.slot ~= 1 then return end
  local v = tonumber(m.v)
  if not v then return end
  local now = love.timer.getTime()
  -- money still moving here (an ease event queued, our own change on its way): not now
  if now - (D.bank_t or 0) < 3 or D.bank_pending() ~= 0 then return end
  if math.abs((G.GAME.dollars or 0) - v) > 0.001 then
    D.log('BANK fix %s -> %s (host)', num(G.GAME.dollars), num(v))
    G.GAME.dollars = v
    local ui = G.HUD and G.HUD:get_UIE_by_ID('dollar_text_UI')
    if ui and ui.config.object then pcall(ui.config.object.update, ui.config.object) end
  end
end

-- host: send the total once money has been still for 3 s (and every 10 s anyway)
function D.bank_update()
  if D.cfg.bank ~= 'on' or D.role ~= 'host' or not D.coop() then return end
  local now = love.timer.getTime()
  local v = G.GAME.dollars or 0
  if now - (D.bank_t or 0) < 3 then return end
  if D.bank_pending() ~= 0 then D.bank_t = now; return end
  if v ~= D.bank_sent or now - (D.bank_sent_t or 0) > 10 then
    D.bank_sent, D.bank_sent_t = v, now
    D.send({t = 'bankt', v = num(v)})
  end
end

-- select_blind called by the mod (the guest following, the bot) gets what a real
-- button has: Steamodded reads the blind's tag from e.UIBox
function D.blind_button(key)
  local box = G.blind_select_opts and G.GAME.blind_on_deck and G.blind_select_opts[string.lower(G.GAME.blind_on_deck)]
  if not (box and box.get_UIE_by_ID) then box = {get_UIE_by_ID = function() return nil end} end
  return {config = {ref_table = G.P_BLINDS[key]}, UIBox = box}
end

-- the Steamodded mods this game loaded, 'id@version' sorted ('' without Steamodded)
function D.mods_list()
  if not (SMODS and SMODS.Mods) then return '' end
  local t = {}
  for id, m in pairs(SMODS.Mods) do
    if m.can_load and not m.disabled and id ~= 'Lovely' and id ~= 'Balatro' and id ~= 'lovely-compat-BalatroCoop' and id ~= 'BalatroCoop' then t[#t + 1] = id .. '@' .. tostring(m.version) end
  end
  table.sort(t)
  return table.concat(t, ',')
end

-- an open booster pack: the game's five pack states, or Steamodded's one
function D.is_pack_state(s)
  local S = G.STATES
  return s == S.TAROT_PACK or s == S.PLANET_PACK or s == S.SPECTRAL_PACK or s == S.STANDARD_PACK
    or s == S.BUFFOON_PACK or (S.SMODS_BOOSTER_OPENED ~= nil and s == S.SMODS_BOOSTER_OPENED)
end

-- every player needs the same Steamodded mods (a modded deck, joker or card the other
-- game doesn't have can't be shown or given). Sent in 'hi'; a difference is shown.
function D.mods_wire()
  local ok, l = pcall(D.mods_list)
  l = ok and l or ''
  l = l:gsub('%s', '_')
  return l == '' and '-' or l
end
function D.mods_compare(P, theirs)
  local mine = D.mods_wire()
  theirs = theirs or '-'
  if theirs == mine then return end
  local function set(l)
    local t = {}
    for x in l:gmatch('[^,]+') do if x ~= '-' then t[x] = true end end
    return t
  end
  local a, b = set(mine), set(theirs)
  local only_mine, only_theirs = {}, {}
  for x in pairs(a) do if not b[x] then only_mine[#only_mine + 1] = x end end
  for x in pairs(b) do if not a[x] then only_theirs[#only_theirs + 1] = x end end
  table.sort(only_mine); table.sort(only_theirs)
  D.log('MODS differ with %s: only here=%s only there=%s', tostring(P.slot), table.concat(only_mine, ','), table.concat(only_theirs, ','))
  D.toast(string.format(L('mods_diff'), D.peer_name(P),
    #only_mine > 0 and table.concat(only_mine, ', ') or '-', #only_theirs > 0 and table.concat(only_theirs, ', ') or '-'))
end

------------------------------------------------------------ pool repair
-- G.GAME.used_jokers keeps jokers and consumables out of the shop while one exists in
-- this run (without Showman). Before 0.7.6 the screen copy marked every card it showed
-- there and never cleared it, so seen jokers stopped coming. At each shop: keep only
-- what really is on the table, in the shop or in an open pack.
function D.used_repair()
  local used = G.GAME and G.GAME.used_jokers
  if not used then return end
  local here = {}
  for _, a in ipairs({G.jokers, G.consumeables, G.shop_jokers, G.pack_cards}) do
    for _, c in ipairs(a and a.cards or {}) do
      if c.config and c.config.center then here[c.config.center.key] = true end
    end
  end
  local SETS = {Joker = true, Tarot = true, Planet = true, Spectral = true}
  local n = 0
  for k in pairs(used) do
    local ct = G.P_CENTERS[k]
    if ct and SETS[ct.set] and not here[k] then used[k] = nil; n = n + 1 end
  end
  if n > 0 then D.log('POOL repair freed=%d', n) end
end
function D.used_repair_update()
  local shop = G.STATE == G.STATES.SHOP and G.shop_jokers and #G.shop_jokers.cards > 0
  if shop and not D.used_repaired then D.used_repaired = true; D.used_repair()
  elseif not shop then D.used_repaired = nil end
end

------------------------------------------------------------ partner view
-- Tab (gamepad: Select/Back) opens a big in-game window with another player's table:
-- jokers, consumables, money, hands/discards, and what that player sees right now (the
-- blind screen, the round with the hand and the played cards, the shop, the open pack).
-- Each press shows the next player; after the last one it closes. Esc / B close too.
-- The cards are real game cards loaded from that player's Card:save, so hovering one
-- shows its text as usual. Nothing in the window can be played or bought; the own game
-- waits under it like under any menu.
-- Sync: the viewer sends 'watch' (every 3 s while open); the watched player sends its
-- table ('view', zlib + base64 of STR_PACK) every 0.15 s when it changed, only while
-- someone watches.
D.watchers = {}

local function card_saves(cards, fullDeck)
  local t = {}
  for _, c in ipairs(cards or {}) do
    if not fullDeck and (c.facing=='back' or c.sprite_facing=='back') then
      t[#t+1]={sort_id=c.sort_id,duoHidden=true}
    else
      local ok, s = pcall(c.save, c)
      if ok and s then t[#t + 1] = s end
    end
  end
  return t
end

local LEFT_SUITS = {'Spades', 'Hearts', 'Clubs', 'Diamonds'}
function D.left_pack()
  local out, stone = {}, false
  for _, c in pairs(G.playing_cards or {}) do
    if type(c) == 'table' and c.ability and c.base then
      local isStone = c.ability.effect == 'Stone Card'
      stone = stone or isStone
      if (c.area and c.area == G.deck) or c.ability.wheel_flipped then
        local own, mask = 0, 0
        for i, k in ipairs(LEFT_SUITS) do
          if c.base.suit == k then own = i end
          if not isStone and c:is_suit(k) then mask = mask + 2 ^ (i - 1) end
        end
        if own > 0 then
          out[#out + 1] = string.format('%d.%d.%d.%d.%d', own, c.base.id or 0, mask, isStone and 1 or 0, c.ability.wheel_flipped and 1 or 0)
        end
      end
    end
  end
  table.sort(out)
  return (stone and 's' or '-') .. table.concat(out, ',')
end
function D.left_cards(text)
  local list = {}
  local zero = function() return 0 end
  if text:sub(1, 1) == 's' then
    list[1] = {ability = {effect = 'Stone Card'}, base = {suit = 'Spades', id = 2}, get_nominal = zero, is_suit = function() return false end}
  end
  for own, id, mask, stone, wheel in text:gmatch('(%d)%.(%d+)%.(%d+)%.(%d)%.(%d)') do
    local m = tonumber(mask)
    list[#list + 1] = {area = G.deck, get_nominal = zero, base = {suit = LEFT_SUITS[tonumber(own)], id = tonumber(id)},
      ability = {effect = stone == '1' and 'Stone Card' or '', wheel_flipped = wheel == '1' or nil},
      is_suit = function(_, k)
        for i, s in ipairs(LEFT_SUITS) do if s == k then return math.floor(m / 2 ^ (i - 1)) % 2 == 1 end end
        return false
      end}
  end
  return list
end

function D.view_snapshot(with_deck)
  if not (in_run() and G.jokers) then return {ph = phase()} end
  local g, S = G.GAME, G.STATES
  local s = {ph = phase(), money = g.dollars, hands = g.current_round.hands_left,
    discards = g.current_round.discards_left, ante = g.round_resets.ante, round = g.round,
    jl = G.jokers.config.card_limit, cl = G.consumeables.config.card_limit,
    jokers = card_saves(G.jokers.cards), cons = card_saves(G.consumeables.cards)}
  s.duoTotal=(g.current_round.current_hand or {}).chip_total_text or ''
  s.left = D.left_pack()
  s.duoTarot = (g.consumeable_usage_total or {}).tarot or 0
  s.tip = D.tip_pack and D.tip_pack(g)
  s.duoHands = {}
  for key,h in pairs(g.hands or {}) do
    if h.visible or (h.played or 0)>0 then
      s.duoHands[key] = {level=h.level, played=h.played or 0, chips=h.chips, mult=h.mult}
    end
  end
  -- for the screen copy: HUD numbers, picked cards, deck, the open pack, blind screen
  local cr = g.current_round
  local ch = cr.current_hand or {}
  s.reroll, s.stake, s.od = cr.reroll_cost, g.stake, g.blind_on_deck
  s.hn, s.hlv, s.hc, s.hm = ch.handname_text, ch.hand_level, ch.chip_text, ch.mult_text
  s.hl = G.hand and G.hand.config.card_limit
  s.hlt = {}
  for _, a in ipairs({G.hand, G.jokers, G.consumeables, G.shop_jokers, G.shop_vouchers, G.shop_booster, G.pack_cards}) do
    for _, c in ipairs(a and not a.REMOVED and a.highlighted or {}) do s.hlt[#s.hlt + 1] = c.sort_id end
  end
  s.deckn = G.deck and #G.deck.cards or 0
  s.deckt = G.playing_cards and #G.playing_cards or 0
  s.shopmax = g.shop and g.shop.joker_max
  s.packsize, s.packchoices = g.pack_size, g.pack_choices
  local st = G.STATE
  if D.is_pack_state(st) then s.packst = st end
  -- Steamodded opens every pack in one state; which pack it is comes with it
  if S.SMODS_BOOSTER_OPENED and st == S.SMODS_BOOSTER_OPENED and SMODS.OPENED_BOOSTER then
    s.packkey = SMODS.OPENED_BOOSTER.config.center.key
  end
  s.scoring = (st == S.HAND_PLAYED) or nil
  local rr = g.round_resets
  s.bch, s.bst, s.btg = rr.blind_choices, rr.blind_states, rr.blind_tags
  s.bkey = tostring(rr.blind_states.Small) .. tostring(rr.blind_states.Big) .. tostring(rr.blind_states.Boss)
    .. tostring(rr.blind_choices.Boss)
  if G.STATE == S.BLIND_SELECT then
    s.blinds = {}
    for _, d in ipairs({'Small', 'Big', 'Boss'}) do
      local key = g.round_resets.blind_choices[d]
      local okt, target = pcall(D.shared_target, key)
      s.blinds[#s.blinds + 1] = {d = d, key = key, st = g.round_resets.blind_states[d],
        tag = g.round_resets.blind_tags and g.round_resets.blind_tags[d], target = okt and target or nil}
    end
  end
  if (s.ph == 'round' or s.ph == 'eval') and g.blind and g.blind.config and g.blind.config.blind then
    s.blind = {key = g.blind.config.blind.key, chips = g.blind.chips}
    s.score = g.chips
  end
  if G.hand and #G.hand.cards > 0 then s.hand = card_saves(G.hand.cards) end
  if G.play and #G.play.cards > 0 then s.play = card_saves(G.play.cards) end
  if G.STATE == S.SHOP and G.shop_jokers then
    s.shop = {j = card_saves(G.shop_jokers.cards), v = card_saves(G.shop_vouchers and G.shop_vouchers.cards),
      b = card_saves(G.shop_booster and G.shop_booster.cards)}
  end
  if G.pack_cards and G.pack_cards.cards and #G.pack_cards.cards > 0 then s.pack = card_saves(G.pack_cards.cards) end
  for _,zone in ipairs({s.hand or {},s.play or {},s.pack or {}}) do
    for _,item in ipairs(zone) do if item.duoHidden then s.duoLocked=true end end
  end
  if with_deck and not s.duoLocked then
    s.deck = card_saves(G.playing_cards,true)
    s.deckin = {}
    for _, c in ipairs(G.playing_cards or {}) do
      if c.area == G.deck and c.sort_id then s.deckin[#s.deckin+1] = c.sort_id end
    end
  end
  return s
end

local function pack_view(t)
  local raw = STR_PACK(t)
  local z = love.data.compress('string', 'zlib', raw)
  return love.data.encode('string', 'base64', z)
end
local function unpack_view(s)
  local z = love.data.decode('string', 'base64', s)
  local raw = love.data.decompress('string', 'zlib', z)
  return STR_UNPACK(raw)
end

-- Watched player: send the table to each watcher when it changed.
function D.view_serve()
  local now = love.timer.getTime()
  if D.cfg.view == 'off' then D.watchers = {}; D.fxQueue=nil; return end
  if not next(D.watchers) then D.fxQueue=nil;return end
  local rapid=G.STATE==G.STATES.HAND_PLAYED or G.STATE==G.STATES.DRAW_TO_HAND or G.STATE==G.STATES.PLAY_TAROT
  local interval=D.fxQueue and .024 or (rapid and .045 or .15)
  if D.view_serve_t and now - D.view_serve_t < interval then return end
  local fx=D.fxQueue
  D.fxQueue=nil
  if fx then D.fxSeq=(D.fxSeq or 0)+1 end
  D.view_serve_t = now
  local packed, packed_deck, base11, pulse11
  for uid, w in pairs(D.watchers) do
    local P = D.peers[uid]
    if now - w.t > 7 or not (P and P.on) then
      D.watchers[uid] = nil
      D.log('VIEW watcher gone %s', uid)
    else
      local data
      if w.deck then
        if not packed_deck then
          local ok, r = pcall(function() return pack_view(D.view_snapshot(true)) end)
          if not ok then D.log('ERR view pack %s', tostring(r)); return end
          packed_deck = r
        end
        data = packed_deck
      else
        if not packed then
          local ok, r = pcall(function()
            local snap=D.view_snapshot(false)
            if fx then
              if D.v11 then base11=pack_view(snap) end
              snap.fx=fx; snap.fxSeq=D.fxSeq
            end
            return pack_view(snap)
          end)
          if not ok then D.log('ERR view pack %s', tostring(r)); return end
          packed = r
        end
        data = packed
      end
      if base11 and not w.deck and P.version==D.VERSION and w.last==base11 then
        pulse11=pulse11 or pack_view({only11=true,fx=fx,fxSeq=D.fxSeq})
        D.send({t='view',to=uid,d=pulse11})
      elseif data ~= w.last then
        w.last = not w.deck and base11 or data
        D.send({t = 'view', to = uid, d = data})
      end
    end
  end
end

-- the watch request from a viewer
function D.on_watch(m, P)
  if m.on == '1' and D.cfg.view ~= 'off' then
    local w = D.watchers[P.uid]
    if not w then
      if not next(D.watchers) then D.fxQueue=nil end
      w = {}
      D.watchers[P.uid] = w
      D.log('VIEW watched by %s', tostring(P.slot))
    end
    if w.deck ~= (m.deck == '1') then w.last = nil; D.view_serve_t = nil end
    w.t, w.deck = love.timer.getTime(), m.deck == '1'
  else
    if D.watchers[P.uid] then D.log('VIEW unwatched by %s', tostring(P.slot)) end
    D.watchers[P.uid] = nil
  end
end

-- Viewer side --------------------------------------------------------------
local PHASE_VIEW = {round = 'ph_round', shop = 'ph_shop', eval = 'ph_eval', menu = 'ph_menu', blind = 'ph_blind',
  blind_wait = 'ph_blind', over = 'ph_over'}

-- Cards from saves in a CardArea of the window; the cards are for looking at only.
local function view_area(list, slots, scale, width_cards)
  list = list or {}
  local n = math.max(#list, slots or 0, 1)
  local w = (width_cards or n) * G.CARD_W * scale
  local area = CardArea(G.ROOM.T.x, G.ROOM.T.h, w, G.CARD_H * scale,
    {card_limit = n, type = 'title', highlight_limit = 0, collection = true, temp_limit = n})
  -- the row spaces its cards by its card width: give it the small card's (with the
  -- default full width small cards bunched up in the middle)
  area.card_w = G.CARD_W * scale
  for _, sv in ipairs(list) do
    local ok, err = pcall(function()
      local c = D.view_card_make(function()
        loading = true
        local c = Card(area.T.x + area.T.w / 2, area.T.y, G.CARD_W, G.CARD_H, G.P_CENTERS.j_joker, G.P_CENTERS.c_base)
        loading = nil
        D.load_theirs(c,sv)
        return c
      end)
      c.duo_view = true
      c.added_to_deck = nil
      c.highlighted = nil
      c:hard_set_T(c.T.x, c.T.y, c.T.w * scale, c.T.h * scale)
      c.states.drag.can = false
      area:emplace(c)
    end)
    loading = nil
    if not ok then D.log('ERR view card %s', tostring(err)) end
  end
  return {n = G.UIT.O, config = {object = area}}
end

-- the window's cards are not this player's: removing them must not touch its own run
-- (Card:remove clears used_jokers for a joker it does not hold, outside a menu)
local orig_card_remove = Card.remove
function Card:remove(...)
  if self.duo_view then
    local o = G.OVERLAY_MENU
    G.OVERLAY_MENU = G.OVERLAY_MENU or true
    local r = orig_card_remove(self, ...)
    G.OVERLAY_MENU = o
    return r
  end
  return orig_card_remove(self, ...)
end

local function vtext(t, scale, colour)
  return {n = G.UIT.T, config = {text = t, scale = scale or 0.35, colour = colour or G.C.UI.TEXT_LIGHT, shadow = true}}
end
local function vrow(nodes, pad)
  return {n = G.UIT.R, config = {align = 'cm', padding = pad or 0.05}, nodes = nodes}
end
local function vbox(nodes, colour)
  return {n = G.UIT.C, config = {align = 'cm', padding = 0.08, r = 0.1, colour = colour or {0, 0, 0, 0.25}}, nodes = nodes}
end
local function lname(set, key)
  local ok, n = pcall(localize, {type = 'name_text', set = set, key = key})
  return ok and n or tostring(key)
end

local function view_definition()
  local v = D.view
  local P = v.P
  local s = v.snap
  local col = D.PLAYER_COLOURS[P.slot or 4] or G.C.GOLD
  local nodes = {}
  -- header: whose table, where they are, the keys
  local where = s and L(PHASE_VIEW[s.ph or ''] or 'ph_away') or L('view_wait')
  nodes[#nodes + 1] = vrow({
    {n = G.UIT.C, config = {align = 'cm', padding = 0.08, r = 0.1, colour = col}, nodes = {vtext(D.peer_name(P), 0.55, G.C.WHITE)}},
    {n = G.UIT.B, config = {w = 0.3, h = 0.1}},
    vtext(where, 0.45),
    {n = G.UIT.B, config = {w = 0.6, h = 0.1}},
    vtext(L('view_keys'), 0.3, G.C.UI.TEXT_INACTIVE)})
  if not s then
    nodes[#nodes + 1] = vrow({vtext(L('view_wait'), 0.4)}, 0.4)
    return nodes
  end
  -- numbers
  local info = {vtext('$' .. tostring(s.money or 0), 0.45, G.C.MONEY), {n = G.UIT.B, config = {w = 0.4, h = 0.1}},
    vtext(L('view_hands') .. ' ' .. tostring(s.hands or 0), 0.4, G.C.BLUE), {n = G.UIT.B, config = {w = 0.3, h = 0.1}},
    vtext(L('view_discards') .. ' ' .. tostring(s.discards or 0), 0.4, G.C.RED), {n = G.UIT.B, config = {w = 0.4, h = 0.1}},
    vtext(L('view_ante') .. ' ' .. tostring(s.ante or '?') .. '   ' .. L('view_round') .. ' ' .. tostring(s.round or '?'), 0.35)}
  if s.blind then
    info[#info + 1] = {n = G.UIT.B, config = {w = 0.4, h = 0.1}}
    info[#info + 1] = vtext(lname('Blind', s.blind.key) .. ': ' .. number_format(s.score or 0) .. ' / ' .. number_format(s.blind.chips or 0), 0.4, G.C.GOLD)
  end
  nodes[#nodes + 1] = vrow(info)
  if v.deck then
    -- the whole deck by suit
    local by = {Spades = {}, Hearts = {}, Clubs = {}, Diamonds = {}, other = {}}
    for _, sv in ipairs(s.deck or {}) do
      local suit = sv.base and sv.base.suit
      table.insert(by[suit] or by.other, sv)
    end
    local total = 0
    for _, suit in ipairs({'Spades', 'Hearts', 'Clubs', 'Diamonds', 'other'}) do
      local list = by[suit]
      table.sort(list, function(a, b) return ((a.base and a.base.id) or 0) > ((b.base and b.base.id) or 0) end)
      total = total + #list
      if #list > 0 then nodes[#nodes + 1] = vrow({view_area(list, 0, 0.6, 13)}, 0.02) end
    end
    nodes[#nodes + 1] = vrow({vtext(string.format(L('view_deck_n'), total), 0.35)})
  else
    -- jokers and consumables
    nodes[#nodes + 1] = vrow({
      vbox({vrow({vtext(L('view_jokers') .. ' ' .. #(s.jokers or {}) .. '/' .. tostring(s.jl or 0), 0.3)}, 0.02),
        vrow({view_area(s.jokers, s.jl, 0.85)}, 0.02)}),
      {n = G.UIT.B, config = {w = 0.3, h = 0.1}},
      vbox({vrow({vtext(L('view_cons') .. ' ' .. #(s.cons or {}) .. '/' .. tostring(s.cl or 0), 0.3)}, 0.02),
        vrow({view_area(s.cons, s.cl, 0.85)}, 0.02)})})
    -- what the player looks at
    if s.blinds then
      local cols = {}
      for _, b in ipairs(s.blinds) do
        local st = b.st == 'Select' and 'Current' or b.st
        local okst, stn = pcall(localize, st or 'Upcoming', 'blind_states')
        cols[#cols + 1] = vbox({
          vrow({vtext(lname('Blind', b.key), 0.4, G.C.WHITE)}, 0.02),
          vrow({vtext(L('view_target') .. ' ' .. number_format(b.target or 0), 0.32, G.C.RED)}, 0.02),
          vrow({vtext(okst and stn or tostring(st), 0.3)}, 0.02),
          b.tag and vrow({vtext(L('view_tag') .. ': ' .. lname('Tag', b.tag), 0.28)}, 0.02) or nil})
        cols[#cols + 1] = {n = G.UIT.B, config = {w = 0.3, h = 0.1}}
      end
      cols[#cols] = nil
      nodes[#nodes + 1] = vrow(cols, 0.1)
    end
    if s.shop then
      nodes[#nodes + 1] = vrow({
        vbox({vrow({vtext(L('view_shop'), 0.3)}, 0.02), vrow({view_area(s.shop.j, 2, 0.75)}, 0.02)}),
        {n = G.UIT.B, config = {w = 0.2, h = 0.1}},
        vbox({vrow({vtext(L('view_voucher'), 0.3)}, 0.02), vrow({view_area(s.shop.v, 1, 0.75)}, 0.02)}),
        {n = G.UIT.B, config = {w = 0.2, h = 0.1}},
        vbox({vrow({vtext(L('view_packs'), 0.3)}, 0.02), vrow({view_area(s.shop.b, 2, 0.75)}, 0.02)})})
    end
    if s.pack then
      nodes[#nodes + 1] = vrow({vbox({vrow({vtext(L('view_pack'), 0.3)}, 0.02), vrow({view_area(s.pack, 0, 0.75)}, 0.02)})})
    end
    if s.play then
      nodes[#nodes + 1] = vrow({vbox({vrow({vtext(L('view_play'), 0.3)}, 0.02), vrow({view_area(s.play, 0, 0.7)}, 0.02)})})
    end
    if s.hand then
      nodes[#nodes + 1] = vrow({vbox({vrow({vtext(L('view_hand'), 0.3)}, 0.02), vrow({view_area(s.hand, 0, 0.7, math.min(#s.hand, 9))}, 0.02)})})
    end
  end
  nodes[#nodes + 1] = vrow({UIBox_button{button = 'duo_view_deck', label = {v.deck and L('view_table') or L('view_deck')},
    minw = 3, minh = 0.6, scale = 0.4, colour = G.C.BLUE}}, 0.05)
  return nodes
end

local function watch(P, on, deck)
  D.send({t = 'watch', to = P.uid, on = on and 1 or 0, deck = deck and 1 or 0})
end

-- the other player's deck in the game's own deck window (suits, ranks, face cards...):
-- their cards are made here for a moment, the game's view_deck copies them
local function deck_definition(v)
  local s = v.snap
  local temp = {}
  for _, sv in ipairs(s.deck) do
    local c = D.view_card_make(function()
      loading = true
      local c = Card(G.ROOM.T.x, G.ROOM.T.h, G.CARD_W, G.CARD_H, G.P_CENTERS.j_joker, G.P_CENTERS.c_base)
      loading = nil
      c:load(sv)
      return c
    end)
    c.duo_view = true
    c.added_to_deck = nil
    temp[#temp + 1] = c
  end
  local mine, viewing = G.playing_cards, G.VIEWING_DECK
  G.playing_cards = temp
  -- The game's view dims the cards that are not in the deck by checking their area
  local left, inside = s.deckin and not v.deckFull, {}
  for _, id in ipairs(s.deckin or {}) do inside[id] = true end
  if left then for i, c in ipairs(temp) do if inside[s.deck[i].sort_id] then c.area = G.deck end end end
  local ok, def = pcall(D.view_card_make, function() return G.UIDEF.view_deck(left or false) end)
  for _, c in ipairs(temp) do c.area = nil end
  G.playing_cards, G.VIEWING_DECK = mine, viewing
  for _, c in ipairs(temp) do pcall(c.remove, c) end
  if not ok then error(def) end
  def.n = G.UIT.C -- the game's root node, placed inside our window
  def = vrow({def}, 0.02)
  local col = D.PLAYER_COLOURS[v.P.slot] or G.C.GOLD
  return {
    vrow({{n = G.UIT.C, config = {align = 'cm', padding = 0.08, r = 0.1, colour = col}, nodes = {vtext(D.v11 and D.v11.name(v.P) or D.peer_name(v.P), 0.55, G.C.WHITE)}},
      {n = G.UIT.B, config = {w = 0.3, h = 0.1}},
      vtext(left and (DUO_T('Left: ')..#s.deckin..DUO_T(' of ')..#s.deck) or (DUO_T('Full deck: ')..#s.deck), 0.45)}),
    def,
    {n = G.UIT.R, config = {align = 'cm', padding = 0.1}, nodes = {
      s.deckin and UIBox_button{button = 'v11DeckMode', label = {left and DUO_T('View full deck') or DUO_T('View cards left')}, minw = 4.4, minh = 0.6, scale = 0.4, colour = G.C.ORANGE, col = true} or nil,
      UIBox_button{button = 'duo_view_deck', label = {DUO_T('Back to their table')}, minw = 4, minh = 0.6, scale = 0.4, colour = G.C.BLUE, col = true}}}}
end

function D.view_show()
  local v = D.view
  if not v then return end
  local ok, nodes
  if v.deck and v.snap and v.snap.duoLocked then
    ok,nodes=true,{vrow({vtext(DUO_T('Deck hidden while there are face-down cards'),0.43)})}
  elseif v.deck and v.snap and v.snap.deck then
    -- built once: the deck window does not follow every played hand
    ok, nodes = pcall(deck_definition, v)
    if ok then v.deck_built = true; v.deckShown = v.snap.deckn; v.deckStale = nil; watch(v.P, true, false) end
  elseif v.deck then
    ok, nodes = true, {vrow({vtext(DUO_T('Loading their deck...'), 0.43)})}
  else
    ok, nodes = pcall(view_definition)
  end
  if not ok then D.log('ERR view ui %s', tostring(nodes)); nodes = {vrow({vtext('?', 0.4)})} end
  v.showing = true
  local big = {n = G.UIT.C, config = {align = 'tm', minw = G.ROOM.T.w * 0.8, minh = G.ROOM.T.h * 0.72, padding = 0.05}, nodes = nodes}
  G.FUNCS.overlay_menu{definition = create_UIBox_generic_options({contents = {big}, back_func = 'duo_view_close'})}
  v.box = G.OVERLAY_MENU
  v.showing = nil
  D.log('VIEW show p=%s ph=%s deck=%s jokers=%d hand=%d', tostring(v.P.slot), tostring(v.snap and v.snap.ph),
    tostring(v.deck), v.snap and #(v.snap.jokers or {}) or -1, v.snap and #(v.snap.hand or {}) or -1)
end



function D.view_open(P)
  if D.view and D.view.P ~= P then watch(D.view.P, false) end
  D.view = {P = P, deck = false, watch_t = love.timer.getTime()}
  watch(P, true, false)
  D.view_show()
end

function D.view_close()
  local v = D.view
  if not v then return end
  D.view = nil
  watch(v.P, false)
  if G.OVERLAY_MENU and G.OVERLAY_MENU == v.box then G.FUNCS.exit_overlay_menu() end
  D.log('VIEW close')
end

-- Tab / Select: the next player in slot order (the host and the others alike), then
-- back to the own table
function D.view_next()
  if not (D.coop() and D.cfg.view ~= 'off') then return false end
  local t=love.timer.getTime()
  if t<(D.tabAfter or 0) or G.screenwipe or G.OVERLAY_MENU then return true end
  if not D.view and (D.usingCard() or G.STATE==G.STATES.NEW_ROUND or G.STATE==G.STATES.HAND_PLAYED or G.STATE==G.STATES.DRAW_TO_HAND or D.own_easing) then return true end
  D.tabAfter=t+.19
  local list = D.others()
  if #list == 0 then return false end
  if G.OVERLAY_MENU and not D.view then return false end -- another menu is open
  local idx = 0
  if D.view then
    for i, P in ipairs(list) do if P == D.view.P then idx = i end end
  end
  if idx >= #list then D.view_close(); return true end
  D.view_open(list[idx + 1])
  return true
end

G.FUNCS.duo_view_close = function(e) D.view_close() end
G.FUNCS.duo_view_deck = function(e)
  local v = D.view
  if not v then return end
  v.deck = not v.deck
  watch(v.P, true, v.deck)
  if v.deck and not (v.snap and v.snap.deck) then v.snap_wait_deck = true end
  D.view_show()
end

function D.on_view(m, P)
  local v = D.view
  if not (v and v.P == P) then return end
  local ok, snap = pcall(unpack_view, m.d or '')
  if not (ok and type(snap) == 'table') then D.log('ERR view unpack %s', tostring(snap)); return end
  v.snap = snap
  -- redraw unless the player is reading a tooltip right now: then wait a moment
  v.dirty = true
end

function D.view_update()
  local v = D.view
  if not v then return end
  local now = love.timer.getTime()
  -- closed with Esc / B / another menu: stop watching
  if not v.showing and G.OVERLAY_MENU ~= v.box then
    D.view = nil
    watch(v.P, false)
    D.log('VIEW closed by menu')
    return
  end
  if not (v.P.on and D.coop()) or D.cfg.view == 'off' then D.view_close(); return end
  if now - v.watch_t > 3 then v.watch_t = now; watch(v.P, true, v.deck) end
  if v.dirty then
    -- a card under the cursor shows its text: keep it still for up to 2 s
    local h = G.CONTROLLER.hovering and G.CONTROLLER.hovering.target
    local reading = h and h.duo_view
    if not reading or now - (v.shown_t or 0) > 2 then
      v.dirty = nil
      v.shown_t = now
      D.view_show()
    end
  end
end

-- keys: Tab cycles; gamepad Select/Back does the same
local orig_keypressed_view = love.keypressed
love.keypressed = function(key, ...)
  if key == 'tab' and not D.join_edit then
    local ok, used = pcall(D.view_next)
    if ok and used then return end
  end
  return orig_keypressed_view(key, ...)
end
local orig_gamepadpressed_view = love.gamepadpressed
love.gamepadpressed = function(joystick, button, ...)
  if button == 'back' and D.pad_allowed(joystick) then
    local ok, used = pcall(D.view_next)
    if ok and used then return end
  end
  return orig_gamepadpressed_view(joystick, button, ...)
end

------------------------------------------------------------ screen copy
-- The view of another player as a copy of their screen: own table hidden, theirs built
-- at the same places with the game's own pieces (CardAreas at the real areas' spots,
-- the game's HUD / shop / blind screen / pack builders called with that player's data,
-- their buttons cut off). Cards stay alive between updates (keyed by sort_id), so the
-- engine animates what changes: a picked card rises, played cards fly to the middle,
-- discards fly off, drawn cards come from the deck, jokers move. The score count itself
-- is not replayed (its numbers show in the HUD as they arrive).

-- cut every action off a UI definition: the copy only shows
local defang_box
local function defang(node)
  if type(node) ~= 'table' then return end
  if node.config then
    node.config.button = node.config.id == 'run_info_button' and 'duo_peer_info' or nil
    node.config.func = nil
    node.config.one_press = nil
    node.config.focus_args = nil
    local o = node.config.object
    if type(o) == 'table' and o.UIRoot then defang_box(o) end
  end
  for _, c in ipairs(node.nodes or {}) do defang(c) end
end
-- the same on a UIBox already built (its elements are live)
function defang_box(box)
  if type(box) ~= 'table' then return end
  local function walk(e)
    if type(e) ~= 'table' then return end
    if e.config then
      e.config.button = nil
      e.config.func = nil
      e.config.one_press = nil
      e.config.focus_args = nil
      local o = e.config.object
      if type(o) == 'table' and o.UIRoot and o ~= box then defang_box(o) end
    end
    for _, c in pairs(e.children or {}) do
      if type(c) == 'table' and c.config then walk(c) end
    end
  end
  if box and box.UIRoot then walk(box.UIRoot) end
end
D.defang_box = defang_box

local function mark(o)
  if type(o) == 'table' then o.duo_view = true end
  return o
end

-- run a game UI builder with some globals swapped for the copy, restore them after
local function with_globals(swaps, fn)
  local saved = {}
  for k, v in pairs(swaps) do saved[k] = G[k]; G[k] = v end
  D.building_copy = true
  local ok, r = pcall(fn)
  D.building_copy = nil
  local made = {}
  for k in pairs(swaps) do
    made[k] = G[k]
    if saved[k] == nil and type(made[k]) == 'table' then
      -- lend it: a queued event of the builder may still use G[k]; given back when the
      -- copy goes (D.copy_lent)
      mark(made[k])
      D.copy_lent = D.copy_lent or {}
      D.copy_lent[k] = made[k]
    else
      G[k] = saved[k]
    end
  end
  return ok, r, made
end

-- a G.GAME stand-in: the watched player's numbers, anything else read from ours
local function fake_game(s)
  local real = G.GAME
  local cr = setmetatable({
    hands_left = s.hands or 0, discards_left = s.discards or 0, reroll_cost = s.reroll or 5,
    dollars_to_be_earned = '',
    current_hand = {handname_text = s.hn or '', chip_total_text = s.duoTotal or '', hand_level = s.hlv or '',
      chip_text = s.hc or '0', mult_text = s.hm or '0'},
  }, {__index = real.current_round})
  local loc = {}
  for _, d in ipairs({'Small', 'Big', 'Boss'}) do
    local st = (s.bst or {})[d] or 'Upcoming'
    local ok, t = pcall(localize, st, 'blind_states')
    loc[d] = ok and t or st
  end
  local rr = setmetatable({ante = s.ante or 1, blind_ante = s.ante or 1,
    blind_choices = s.bch or {}, blind_states = s.bst or {}, blind_tags = s.btg or {}, loc_blind_states = loc},
    {__index = real.round_resets})
  return setmetatable({current_round = cr, round_resets = rr, dollars = s.money or 0, round = s.round or 0,
    chips = s.score or 0, chips_text = number_format(s.score or 0), stake = s.stake or real.stake,
    win_ante = real.win_ante, shop = {joker_max = s.shopmax or 2}, pack_size = s.packsize or 3,
    pack_choices = s.packchoices or 1, blind_on_deck = s.od or real.blind_on_deck},
    {__index = real})
end
local function with_game(fake, fn)
  local real = G.GAME
  G.GAME = fake
  local ok, r = pcall(fn)
  G.GAME = real
  return ok, r
end

-- Tooltips of a watched table. The game works them out from G.GAME, G.jokers, G.deck and
-- G.playing_cards, which are ours: while a copied card is described (and only then) they are
-- swapped for the watched player's. Nothing of this run or of this profile is written.

-- what the watched player's tooltips need and the rest of the snapshot does not carry
function D.tip_pack(g)
  local cr = g.current_round or {}
  local planets = 0
  for _, u in pairs(g.consumeable_usage or {}) do
    if type(u) == 'table' and u.set == 'Planet' then planets = planets + 1 end
  end
  local blind = g.blind
  local okb, kind = pcall(function() return blind:get_type() end)
  local cards = G.deck and G.deck.cards
  local top = cards and cards[#cards]
  return {idol = cr.idol_card, mail = cr.mail_card, ancient = cr.ancient_card, castle = cr.castle_card,
    odds = g.probabilities and g.probabilities.normal, planets = planets, start = g.starting_deck_size,
    ecto = g.ecto_minus, last = g.last_tarot_planet, buffer = g.dollar_buffer,
    boss = okb and kind == 'Boss' and not blind.disabled or nil,
    top = type(top) == 'table' and top.base and {id = top.base.id, suit = top.base.suit} or nil}
end

-- values the game recounts on every frame from the table in play
local RECOUNTED = {['Steel Joker'] = 'steel_tally', ['Stone Joker'] = 'stone_tally', ['Cloud 9'] = 'nine_tally',
  ["Driver's License"] = 'driver_tally', Throwback = 'x_mult', ['Joker Stencil'] = 'x_mult',
  Swashbuckler = 'mult', Temperance = 'money'}

-- load a card of the other player: shown as they see it, even if it is still locked or not
-- discovered in this profile (that stays as it was)
function D.load_theirs(c, sv)
  sv.params = sv.params or {}
  sv.params.bypass_discovery_center = true
  sv.bypass_lock, sv.bypass_discovery_center, sv.bypass_discovery_ui = true, true, true
  local key = sv.ability and RECOUNTED[sv.ability.name]
  c.duoOwn = key and {key = key, value = sv.ability[key]} or nil
  c:load(sv)
end

do
  local original = Card.update
  if original then
    function Card:update(dt)
      if not self.duo_view then return original(self, dt) end
      local name = self.ability and self.ability.name
      local theirs = (name == 'Blueprint' or name == 'Brainstorm') and D.view and D.view.areas and D.view.areas.jokers
      if theirs and theirs.cards and not theirs.REMOVED then
        -- what they copy depends on the joker next to them
        local mine = G.jokers
        G.jokers = theirs
        local ok, err = pcall(original, self, dt)
        G.jokers = mine
        if not ok then error(err, 0) end
      else
        original(self, dt)
      end
      if self.duoOwn and self.ability then self.ability[self.duoOwn.key] = self.duoOwn.value end
    end
  end
end

-- as many cards as they have: the game only counts them (and reads the next one)
local function card_row(n, top)
  local t = {}
  local stub = {base = top or {id = 11, suit = 'Diamonds'}, ability = {}, config = {center = {}}}
  for i = 1, tonumber(n) or 0 do t[i] = stub end
  return t
end

local function their_game(s)
  local real, tip = G.GAME, s.tip or {}
  local planets = {}
  for i = 1, tonumber(tip.planets) or 0 do planets[i] = {set = 'Planet'} end
  local levels = s.duoHands or {}
  local hands = setmetatable({}, {__index = function(_, k)
    local h = real.hands and real.hands[k]
    return h and setmetatable({level = levels[k] and levels[k].level or 1}, {__index = h})
  end})
  local game = {consumeable_usage_total = setmetatable({tarot = tonumber(s.duoTarot) or '?'}, {__index = real.consumeable_usage_total}),
    dollars = s.money, hands = hands}
  if s.tip then
    game.current_round = setmetatable({idol_card = tip.idol, mail_card = tip.mail, ancient_card = tip.ancient,
      castle_card = tip.castle}, {__index = real.current_round})
    game.probabilities = setmetatable({normal = tip.odds}, {__index = real.probabilities})
    game.consumeable_usage = planets
    game.starting_deck_size, game.ecto_minus = tip.start, tip.ecto or 1
    game.dollar_buffer = tip.buffer or 0
    -- false, not nil: with nil the one of this run would be read
    game.last_tarot_planet = tip.last or false
    game.blind = setmetatable({disabled = not tip.boss, get_type = function() return tip.boss and 'Boss' or 'Small' end},
      {__index = real.blind})
  end
  return setmetatable(game, {__index = real})
end

do
  local original = Card.generate_UIBox_ability_table
  function Card:generate_UIBox_ability_table(...)
    local v = self.duo_view and D.view
    local snap = v and v.snap
    if not (snap and self.ability) then return original(self, ...) end
    local args = {...}
    local game, jokers, deck, playing = G.GAME, G.jokers, G.deck, G.playing_cards
    local ok, result = pcall(function()
      local row = v.areas and v.areas.jokers
      local theirs = their_game(snap)
      G.GAME = theirs
      if row and row.cards and not row.REMOVED then G.jokers = row end
      if snap.deckn then G.deck = setmetatable({cards = card_row(snap.deckn, snap.tip and snap.tip.top)}, {__index = deck}) end
      if snap.deckt then G.playing_cards = card_row(snap.deckt) end
      return original(self, unpack(args))
    end)
    G.GAME, G.jokers, G.deck, G.playing_cards = game, jokers, deck, playing
    if ok then return result end
    if not D.tipErr then D.tipErr = true; D.log('ERR tooltip %s', tostring(result)) end
    return original(self, ...)
  end
end

-- Hide everything that is ours (UIBoxes, card areas, loose cards). Run every frame
-- while the copy shows: our game keeps going underneath and may make new things.
local function hide_mine(v)
  for _, list in ipairs({G.I.UIBOX, G.I.CARDAREA, G.I.CARD}) do
    for _, o in pairs(list) do
      if not o.duo_view and not o.parent and o.states and o.states.visible and o ~= G.OVERLAY_MENU then
        o.states.visible = false
        v.hidden[o] = true
      end
    end
  end
end
local function show_mine(v)
  for o in pairs(v.hidden) do
    if not o.REMOVED and o.states then o.states.visible = true end
  end
  v.hidden = {}
end

local function copy_area(T, cfg)
  cfg.highlight_limit = 0
  local a = CardArea(T.x, T.y, T.w, T.h, cfg)
  return mark(a)
end

local function fix_card(c)
  c.duo_view = true
  c.states.click.can = false
  c.states.drag.can = false
  c.added_to_deck = nil
end

-- a card made for showing (another player's): creating it must not touch this run's
-- pool. Card:set_ability marks its center in G.GAME.used_jokers outside a menu, so a
-- joker seen in a copy stopped showing up in one's own shop.
function D.view_card_make(fn)
  local o = G.OVERLAY_MENU
  G.OVERLAY_MENU = G.OVERLAY_MENU or true
  local ok, r = pcall(fn)
  G.OVERLAY_MENU = o
  if not ok then error(r) end
  return r
end
local function spectator_load(c,sv)
  if c.pinch then c.pinch.x=false end
  if sv.duoHidden or sv.facing=='back' then
    c.facing,c.sprite_facing,c.flipping='back','back',nil
    c.states.hover.can=false
    c.no_ui=true
    c.duoMasked=true
    return
  end
  local reveal=c.duoMasked
  if reveal then
    c.duoMasked,c.no_ui=nil,nil
    c.states.hover.can=true
  end
  D.load_theirs(c,sv)
  if reveal and c.pinch and c.VT and not G.SETTINGS.reduced_motion then
    c.sprite_facing='back';c.flipping='b2f';c.pinch.x=true
  end
end
local function new_card(sv, from)
  local c = D.view_card_make(function()
    loading = true
    local c = Card(from.x, from.y, G.CARD_W, G.CARD_H, G.P_CENTERS.j_joker, G.P_CENTERS.c_base)
    loading = nil
    spectator_load(c,sv)
    return c
  end)
  c:hard_set_T(from.x, from.y, c.T.w, c.T.h)
  fix_card(c)
  return c
end

local function reload_card(c, sv)
  local x, y = c.T.x, c.T.y
  D.view_card_make(function() spectator_load(c,sv) end)
  c.T.x, c.T.y = x, y
  c.VT.w, c.VT.h = c.T.w, c.T.h
  fix_card(c)
end

local function remove_box(v, key)
  local b = v.boxes[key]
  if b and not b.REMOVED then b:remove() end
  v.boxes[key] = nil
end

-- the panel for what the player looks at: shop, blind screen, pack
local PACK_UI = {}
local function pack_builder(st, snap)
  local S = G.STATES
  if S.SMODS_BOOSTER_OPENED and st == S.SMODS_BOOSTER_OPENED then
    local ctr = snap and snap.packkey and G.P_CENTERS[snap.packkey]
    if not (ctr and ctr.create_UIBox) then return nil end
    return function()
      local o = SMODS.OPENED_BOOSTER
      SMODS.OPENED_BOOSTER = {ability = {extra = snap.packsize or 3}, config = {center = ctr}}
      local ok, r = pcall(ctr.create_UIBox, ctr)
      SMODS.OPENED_BOOSTER = o
      if not ok then error(r) end
      return r
    end
  end
  if st == S.TAROT_PACK then return create_UIBox_arcana_pack end
  if st == S.PLANET_PACK then return create_UIBox_celestial_pack end
  if st == S.SPECTRAL_PACK then return create_UIBox_spectral_pack end
  if st == S.STANDARD_PACK then return create_UIBox_standard_pack end
  if st == S.BUFFOON_PACK then return create_UIBox_buffoon_pack end
end

local function build_panel(v)
  local s = v.snap
  -- drop the previous panel and its card rows (their cards go with them)
  for _, k in ipairs({'shop_j', 'shop_v', 'shop_b', 'pack'}) do
    local a = v.areas[k]
    if a then
      for i = #(a.cards or {}), 1, -1 do
        local c = a.cards[i]
        for sid, cc in pairs(v.cards) do if cc == c then v.cards[sid] = nil end end
      end
    end
    v.areas[k] = nil
  end
  for _, k in ipairs({'panel', 'sign', 'prompt'}) do remove_box(v, k) end
  D.copy_hand_place(v)
  local fake = fake_game(s)
  if s.ph == 'shop' and not s.packst then
    local ok, def, made
    ok, def, made = with_globals({shop_jokers = false, shop_vouchers = false, shop_booster = false, SHOP_SIGN = false},
      function()
        local okg, d = with_game(fake, G.UIDEF.shop)
        if not okg then error(d) end
        return d
      end)
    if not ok then D.log('ERR copy shop %s', tostring(def)); return end
    defang(def)
    v.areas.shop_j, v.areas.shop_v, v.areas.shop_b = mark(made.shop_jokers), mark(made.shop_vouchers), mark(made.shop_booster)
    if made.SHOP_SIGN then
      defang_box(made.SHOP_SIGN)
      v.boxes.sign = mark(made.SHOP_SIGN)
      -- the game slides its sign in with an event that moves G.SHOP_SIGN (ours, when we
      -- are in a shop ourselves): put the copy's sign in place directly
      made.SHOP_SIGN.alignment.offset.y = 0
      local hud = v.boxes.hud
      local row = hud and hud:get_UIE_by_ID('row_blind')
      if row then
        made.SHOP_SIGN:set_alignment({major = row, type = 'cm', bond = 'Weak', offset = {x = 0, y = 0}})
      end
      made.SHOP_SIGN.attention_text = true
    end
    local box = UIBox{definition = def, config = {align = 'tmi', offset = {x = 0, y = -5.3}, major = v.areas.hand or G.hand, bond = 'Weak'}}
    v.boxes.panel = mark(box)
  elseif s.packst and pack_builder(s.packst, s) then
    local ok, def, made = with_globals({pack_cards = false}, function()
      local okg, d = with_game(fake, pack_builder(s.packst, s))
      if not okg then error(d) end
      return d
    end)
    if not ok then D.log('ERR copy pack %s', tostring(def)); return end
    defang(def)
    v.areas.pack = mark(made.pack_cards)
    local box = UIBox{definition = def, config = {align = 'tmi', offset = {x = 0, y = -2.2}, major = v.areas.hand or G.hand, bond = 'Weak'}}
    v.boxes.panel = mark(box)
  elseif s.ph == 'blind' or s.ph == 'blind_wait' then
    if not s.bch then return end
    local ok, def, made = with_globals({blind_select_opts = false, blind_prompt_box = false}, function()
      local okg, d = with_game(fake, create_UIBox_blind_select)
      if not okg then error(d) end
      return d
    end)
    if not ok then D.log('ERR copy blinds %s', tostring(def)); return end
    defang(def)
    local box = UIBox{definition = def, config = {align = 'bmi', offset = {x = 0, y = 0}, major = v.areas.hand or G.hand, bond = 'Weak'}}
    box.alignment.offset.y = 0.8 - ((v.areas.hand or G.hand).T.y - G.jokers.T.y) + box.T.h
    v.boxes.panel = mark(box)
    if made and made.blind_prompt_box then
      defang_box(made.blind_prompt_box)
      v.boxes.prompt = mark(made.blind_prompt_box)
    end
    for _, o in pairs(made and made.blind_select_opts or {}) do defang_box(o) end
  end
end

-- the left panel (HUD) with the player's numbers; DynaTexts read the fake tables, so
-- changing them later updates it in place
local function build_hud(v)
  remove_box(v, 'hud')
  v.fake = fake_game(v.snap)
  local ok, def = with_game(v.fake, create_UIBox_HUD)
  if not ok then D.log('ERR copy hud %s', tostring(def)); return end
  defang(def)
  v.boxes.hud = mark(UIBox{definition = def, config = {align = 'cm', offset = {x = 0, y = 0}, major = G.HUD, bond = 'Strong'}})
end
local function update_hud(v)
  local f, s = v.fake, v.snap
  if not f then return end
  f.current_round.hands_left = s.hands or 0
  f.current_round.discards_left = s.discards or 0
  f.dollars = s.money or 0
  f.round = s.round or 0
  f.round_resets.ante = s.ante or 1
  f.chips_text = number_format(s.score or 0)
  local h = f.current_round.current_hand
  h.chip_total_text=s.duoTotal or ''
  h.handname_text, h.hand_level, h.chip_text, h.mult_text = s.hn or '', s.hlv or '', s.hc or '0', s.hm or '0'
end

-- what sits in the blind spot of the HUD: the blind being played, or the phase
local function build_blind_info(v)
  remove_box(v, 'binfo')
  local s = v.snap
  local hud = v.boxes.hud
  local row = hud and hud:get_UIE_by_ID('row_blind')
  if not row or (s.ph == 'shop' and not s.packst) then return end
  local nodes = {}
  local function t(text, scale, colour)
    return {n = G.UIT.R, config = {align = 'cm', padding = 0.03}, nodes = {
      {n = G.UIT.T, config = {text = text, scale = scale, colour = colour or G.C.UI.TEXT_LIGHT, shadow = true}}}}
  end
  if s.blind then
    local okn, name = pcall(localize, {type = 'name_text', set = 'Blind', key = s.blind.key})
    nodes[#nodes + 1] = t(okn and name or tostring(s.blind.key), 0.5, G.C.WHITE)
    nodes[#nodes + 1] = t(L('view_target') .. ' ' .. number_format(s.blind.chips or 0), 0.45, G.C.RED)
    if s.scoring then nodes[#nodes + 1] = t(L('copy_scoring'), 0.4, G.C.GOLD) end
  elseif s.ph == 'blind' or s.ph == 'blind_wait' then
    -- the game's own words there: "Choose your / next Blind"
    local ok1, l1 = pcall(localize, 'ph_choose_blind_1')
    local ok2, l2 = pcall(localize, 'ph_choose_blind_2')
    nodes[#nodes + 1] = t(ok1 and l1 or '', 0.7, G.C.WHITE)
    nodes[#nodes + 1] = t(ok2 and l2 or '', 0.7, G.C.WHITE)
  else
    nodes[#nodes + 1] = t(L(PHASE_VIEW[s.ph or ''] or 'ph_away'), 0.45)
  end
  local def = {n = G.UIT.ROOT, config = {align = 'cm', minw = 4.5, minh = 2.6, r = 0.1, colour = G.C.BLACK, padding = 0.1}, nodes = nodes}
  -- drawn after the copied HUD and the cards (the game draws a box's children before the
  -- box itself, so as a child of the HUD it was hidden under it)
  local box = UIBox{definition = def, config = {major = row, align = 'cm', offset = {x = 0, y = 0}, bond = 'Strong'}}
  box.attention_text = true
  v.boxes.binfo = mark(box)
end

-- header: whose screen, and the keys
-- deck: a stack of backs and "left / total"
function D.bindPeerDeck(o,v)
  o.states.collide.can=true
  o.states.hover.can=true
  o.states.click.can=true
  o.states.drag.can=false
  o.click=function(self)
    if D.view==v and v.areas and not self.REMOVED and not v.deck and not v.info and not G.OVERLAY_MENU then
      G.FUNCS.duo_view_deck()
    end
  end
end
local function update_deck(v)
  local a = v.areas.deck
  D.bindPeerDeck(a,v)
  local n = math.min(v.snap.deckn or 0, 20)
  while #a.cards < n do
    local c = Card(a.T.x, a.T.y, G.CARD_W, G.CARD_H, G.P_CARDS.empty, G.P_CENTERS.c_base)
    fix_card(c)
    c.facing, c.sprite_facing = 'back', 'back'
    D.bindPeerDeck(c,v)
    a:emplace(c)
  end
  while #a.cards > n do
    local c = a.cards[#a.cards]
    a:remove_card(c)
    c:remove()
  end
  v.deck_text.t = string.format('%d/%d', v.snap.deckn or 0, v.snap.deckt or 0)
end

-- The copy's hand: the game lays a hand out by the global G.STATE and G.hand (fanned
-- and lifted in Tarot/Planet/Spectral packs, raised while choosing cards), so the copy
-- followed the viewer's own state: someone in a round watching a player in a Tarot pack
-- saw the pack cards half hidden behind a hand that sat where a round's hand sits.
-- The copy's hand and the panels hung on it follow the watched player's state instead.
local function copy_state(v)
  local s = v.snap or {}
  if s.packst and D.is_pack_state(s.packst) then return s.packst end
  if s.ph == 'round' then return G.STATES.SELECTING_HAND end
  return G.STATES.SHOP
end
function D.copy_hand_place(v)
  local a = v.areas and v.areas.hand
  if not a then return end
  local st = copy_state(v)
  a.T.y = G.TILE_H - a.T.h - 1.9 * ((st == G.STATES.SELECTING_HAND and not v.peek) and 1 or 0)
end
local function copy_hand_area(v, T)
  local a = copy_area(T, {card_limit = 8, type = 'hand'})
  local align = a.align_cards
  a.align_cards = function(self, ...)
    -- A queued layout can outlive the Tab snapshot and its CardArea.
    if self.REMOVED or not self.cards or not self.children or not v.areas or v.areas.hand ~= self then return end
    D.copy_hand_place(v)
    local os, oh = G.STATE, G.hand
    G.STATE, G.hand = copy_state(v), self
    local ok, err = pcall(align, self, ...)
    G.STATE, G.hand = os, oh
    if not ok then error(err) end
  end
  return a
end

function D.copy_open(v)
  v.hidden, v.cards, v.cardstr, v.areas, v.boxes, v.gone = {}, {}, {}, {}, {}, {}
  local cons = G.consumeables
  v.areas.jokers = copy_area(G.jokers.T, {card_limit = 5, type = 'joker'})
  v.areas.cons = copy_area(cons.T, {card_limit = 2, type = 'joker'})
  v.areas.hand = copy_hand_area(v, G.hand.T)
  v.areas.play = copy_area(G.play.T, {card_limit = 5, type = 'play'})
  v.areas.deck = copy_area(G.deck.T, {card_limit = 52, type = 'deck'})
  v.areas.discard = copy_area(G.discard.T, {card_limit = 500, type = 'discard'})
  v.deck_text = {t = ''}
  v.boxes.decktext = mark(UIBox{definition = {n = G.UIT.ROOT, config = {align = 'cm', colour = G.C.CLEAR}, nodes = {
    {n = G.UIT.T, config = {ref_table = v.deck_text, ref_value = 't', scale = 0.4, colour = G.C.WHITE, shadow = true}}}},
    config = {align = 'bm', offset = {x = 0, y = 0.1}, major = v.areas.deck, bond = 'Strong'}})

  v.boxes.returnHome=mark(D.makeDeckButton(v.areas.deck,true))
  hide_mine(v)
  D.log('COPY open p=%s', tostring(v.P.slot))
end

function D.copy_close(v)
  if not v or not v.areas then return end
  -- our table back first: 0.7.4 failed on a removed card row below and left it hidden
  -- ("everything vanished after the view", playtest)
  show_mine(v)
  for _, b in pairs(v.boxes) do if not b.REMOVED then pcall(b.remove, b) end end
  for _, a in pairs(v.areas) do
    local cards = a.cards or {}
    for i = #cards, 1, -1 do
      local c = cards[i]
      if c and not c.REMOVED then pcall(c.remove, c) end
    end
    if not a.REMOVED then pcall(a.remove, a) end
  end
  for c in pairs(v.gone or {}) do if not c.REMOVED then pcall(c.remove, c) end end
  -- a queued game event may still want a lent global this frame: give them back a
  -- moment later
  G.E_MANAGER:add_event(Event({trigger = 'after', delay = 0.5, blocking = false, blockable = false,
    func = function() D.copy_return_lent(true); return true end}))
  v.areas, v.boxes, v.cards = nil, nil, nil
  D.log('COPY close')
end

local function shop_price(c, zone, cost)
  local tag = c.children and c.children.price
  local shop = zone == 'shop_j' or zone == 'shop_v' or zone == 'shop_b'
  if not shop or not tonumber(cost) then
    if tag then
      c.children.price = nil
      if not tag.REMOVED then tag:remove() end
    end
    return
  end
  c.duoPrice = cost
  if tag and not tag.REMOVED then return end
  c.children.price = mark(UIBox{
    definition = {n = G.UIT.ROOT, config = {minw = 0.6, align = 'tm', colour = darken(G.C.BLACK, 0.2), shadow = true, r = 0.05, padding = 0.05, minh = 1}, nodes = {
      {n = G.UIT.R, config = {align = 'cm', colour = lighten(G.C.BLACK, 0.1), r = 0.1, minw = 1, minh = 0.55, emboss = 0.05, padding = 0.03}, nodes = {
        {n = G.UIT.O, config = {object = DynaText({string = {{prefix = localize('$'), ref_table = c, ref_value = 'duoPrice'}}, colours = {G.C.MONEY}, shadow = true, silent = true, bump = true, pop_in = 0, scale = 0.5})}}}}}},
    config = {align = 'tm', offset = {x = 0, y = zone == 'shop_b' and 0.5 or 0.38}, major = c, bond = 'Weak', parent = c}})
end

-- put the snapshot on the copy
function D.copy_apply(v)
  local s = v.snap
  if not s then return end
  -- panels follow the phase / pack
  local pkey = tostring(s.ph) .. ':' .. tostring(s.packst) .. ':' .. tostring(s.ante) .. ':' .. tostring(s.round)
    .. ':' .. tostring(s.bkey)
  if not v.boxes.hud then pcall(build_hud, v) end
  if pkey ~= v.panel_key then
    v.panel_key = pkey
    local ok, err = pcall(build_panel, v)
    if not ok then D.log('ERR copy panel %s', tostring(err)) end
    ok, err = pcall(build_blind_info, v)
    if not ok then D.log('ERR copy blind info %s', tostring(err)) end
  elseif v.scoring ~= s.scoring then
    pcall(build_blind_info, v)
  end
  v.scoring = s.scoring
  if not v.boxes.hud then pcall(build_hud, v) end
  update_hud(v)
  v.areas.jokers.config.card_limit = s.jl or 5
  v.areas.cons.config.card_limit = s.cl or 2
  v.areas.hand.config.card_limit = s.hl or 8
  local hl = {}
  for _, sid in ipairs(s.hlt or {}) do hl[sid] = true end
  local zones = {jokers = s.jokers, cons = s.cons, hand = s.hand, play = s.play}
  if s.shop then zones.shop_j, zones.shop_v, zones.shop_b = s.shop.j, s.shop.v, s.shop.b end
  if s.pack then zones.pack = s.pack end
  local seen = {}
  local deck_T = v.areas.deck.T
  for zone, list in pairs(zones) do
    local area = v.areas[zone]
    if area then
      local order = {}
      for _, sv in ipairs(list or {}) do
        local sid = sv.sort_id
        if sid and not seen[sid] then
          seen[sid] = true
          local packed = STR_PACK(sv)
          local c = v.cards[sid]
          if not c or c.REMOVED then
            -- a card drawn into the hand comes from the deck; others appear in place
            local from = (zone == 'hand') and deck_T or area.T
            c = new_card(sv, {x = from.x, y = from.y})
            v.cards[sid] = c
          elseif v.cardstr[sid] ~= packed then
            reload_card(c, sv)
          end
          v.cardstr[sid] = packed
          if c.area ~= area then
            if c.area and not c.area.REMOVED and c.area.cards then c.area:remove_card(c) end
            area:emplace(c,nil,c.duoMasked)
          end
          shop_price(c, zone, sv.cost)
          local was = c.highlighted
          c.highlighted = hl[sid] or false
          -- the player picked it (a shop card, a pack card, a joker to sell): it jumps up
          if c.highlighted and not was then pcall(c.juice_up, c, 0.25, 0.25) end
          order[#order + 1] = c
        end
      end
      -- the player's order (sorting, moved jokers)
      local inorder = {}
      for _, c in ipairs(order) do inorder[c] = true end
      for _, c in ipairs(area.cards) do if not inorder[c] then order[#order + 1] = c end end
      area.cards = order
      area:set_ranks()
      if #order > 0 and (not area.duoPlaced or area.duoCount ~= #order) then
        area:align_cards()
        if not v.firstPaint then area:hard_set_cards() end
        area.duoPlaced=true
        area.duoCount=#order
      end
    end
  end
  -- cards that are gone (discarded, played out, sold, used): off to the discard pile
  local now = love.timer.getTime()
  for sid, c in pairs(v.cards) do
    if not seen[sid] then
      v.cards[sid] = nil
      v.cardstr[sid] = nil
      if c.area and not c.area.REMOVED and c.area.cards then c.area:remove_card(c) end
      if c.REMOVED then
        v.gone[c] = nil
      else
        v.areas.discard:emplace(c)
        v.gone[c] = now
      end
    end
  end
  if v.areas.hand and not v.areas.hand.REMOVED and #v.areas.hand.cards>0 then
    v.areas.hand:set_ranks()
    v.areas.hand:align_cards()
  end
  update_deck(v)
  v.firstPaint=true
end

-- globals lent to the copy (see with_globals): back to nil once nothing queued can use
-- them, or to ours as soon as our game made its own
local function return_lent(force)
  for k, o in pairs(D.copy_lent or {}) do
    if G[k] ~= o then
      D.copy_lent[k] = nil
    elseif force or o.REMOVED then
      G[k] = nil
      D.copy_lent[k] = nil
    end
  end
end
D.copy_return_lent = return_lent

-- cursor on the copy's deck (or the gamepad's left trigger): the game's own deck preview
function D.copy_peek(v)
  local a, C, over = v.areas.deck, G.CONTROLLER, false
  if a and not a.REMOVED and v.snap and v.snap.left and not v.deck and not v.info and not G.OVERLAY_MENU then
    if C.HID.controller then
      over = C.held_buttons.triggerleft and true or false
    else
      over = a.states.collide.is
      for _, c in ipairs(a.cards) do over = over or c.states.collide.is end
    end
  end
  if not over then
    if v.peek then v.peek = nil; remove_box(v, 'peek') end
    return
  end
  if v.peek == v.snap.left then return end
  v.peek = v.snap.left
  remove_box(v, 'peek')
  local real = G.playing_cards
  G.playing_cards = D.left_cards(v.peek)
  local ok, def = pcall(G.UIDEF.deck_preview)
  G.playing_cards = real
  if not ok then D.log('ERR copy peek %s', tostring(def)); return end
  local box = mark(UIBox{definition = def, config = {align = 'tm', offset = {x = 0, y = -0.8}, major = v.areas.hand, bond = 'Weak'}})
  box.attention_text = true
  box.states.collide.can = false
  v.boxes.peek = box
end

-- every frame while the copy shows
function D.copy_frame(v)
  if not v.areas then return end
  hide_mine(v)
  D.copy_peek(v)
  local now = love.timer.getTime()
  for c, t in pairs(v.gone) do
    if now - t > 1.5 then
      v.gone[c] = nil
      if c.area and not c.area.REMOVED and c.area.cards then c.area:remove_card(c) end
      if not c.REMOVED then pcall(c.remove, c) end
    end
  end
end

-- The view entry points, now on the screen copy (the card window above stays for the
-- deck: D / gamepad Y shows it, again goes back).
function D.view_open(P)
  if D.view then D.view_close() end
  D.view = {P = P, deck = false, watch_t = love.timer.getTime()}
  D.send({t = 'watch', to = P.uid, on = 1, deck = 0})
  local ok, err = pcall(D.copy_open, D.view)
  if not ok then D.log('ERR copy open %s', tostring(err)); return end
  local cache=P.duoPreview
  if cache and cache.run==G.GAME and cache.round==G.GAME.round and D.view.watch_t-cache.t<2 then
    D.view.snap=cache.snap
    local good,why=pcall(D.copy_apply,D.view)
    if not good then D.log('ERR preview %s',tostring(why)) end
  end
end

function D.view_close()
  local v = D.view
  if not v then return end
  D.view = nil
  D.send({t = 'watch', to = v.P.uid, on = 0, deck = 0})
  if v.info and G.OVERLAY_MENU == v.info then G.FUNCS.exit_overlay_menu() end
  if v.deck and G.OVERLAY_MENU and G.OVERLAY_MENU == v.box then G.FUNCS.exit_overlay_menu() end
  local ok, err = pcall(D.copy_close, v)
  if not ok then D.log('ERR copy close %s', tostring(err)) end
  D.log('VIEW close')
end

G.FUNCS.duo_view_close = function(e)
  if D.view and D.view.info then
    local info=D.view.info
    D.view.info=nil
    if G.OVERLAY_MENU==info then G.FUNCS.exit_overlay_menu() end
    return
  end
  -- the deck window's Back: back to the screen copy
  local v = D.view
  if v and v.deck then
    v.deck = false
    D.send({t = 'watch', to = v.P.uid, on = 1, deck = 0})
    if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
  else
    D.view_close()
  end
end
G.FUNCS.duo_view_deck = function(e)
  local v = D.view
  if not v then return end
  if v.deck or v.info then G.FUNCS.duo_view_close(); return end
  v.deck, v.deck_built = true, nil
  D.send({t = 'watch', to = v.P.uid, on = 1, deck = 1})
  D.view_show()
end

function D.on_view(m, P)
  local v = D.view
  if not (v and v.P == P) then return end
  local ok, snap = pcall(function()
    local z = love.data.decode('string', 'base64', m.d or '')
    return STR_UNPACK(love.data.decompress('string', 'zlib', z))
  end)
  if not (ok and type(snap) == 'table') then D.log('ERR view unpack %s', tostring(snap)); return end
  if snap.only11 then
    if v.snap and not v.deck and snap.fxSeq~=v.lastFx then
      v.lastFx=snap.fxSeq;D.playEffects(v,snap.fx)
    end
    return
  end
  if v.deck and (v.deck_built or v.snap and v.snap.deck) then
    local t = love.timer.getTime()
    -- While drawing, cards are face down for a moment: only hide the deck if they stay that way
    v.lockT = snap.duoLocked and (v.lockT or t) or nil
    if not (v.lockT and t - v.lockT > 1.5) and (v.deck_built or not snap.deck) then
      if not snap.deck then v.later = snap end
      if snap.duoLocked then
        v.deckStale = t
        if not v.deck_built then v.deck_built = true; D.send({t = 'watch', to = v.P.uid, on = 1, deck = 0}) end
      elseif snap.deckn ~= v.deckShown and v.deckStale11 ~= snap.deckn then
        v.deckStale, v.deckStale11 = t, snap.deckn
      end
      return
    end
  end
  v.later = nil
  if v.deck and snap.duoLocked then v.deck_built=nil end
  local fx,seq=snap.fx,snap.fxSeq
  snap.fx,snap.fxSeq=nil,nil
  if not v.deck and not snap.deck then
    P.duoPreview={t=love.timer.getTime(),run=G.GAME,round=G.GAME.round,snap=snap}
  end
  v.snap = snap
  if v.deck then
    v.dirty = true
  else
    D.fxCopy=true
    local oka, err = pcall(D.copy_apply, v)
    D.fxCopy=nil
    if not oka then D.log('ERR copy apply %s', tostring(err))
    elseif fx and seq and seq~=v.lastFx then
      v.lastFx=seq
      local ok,why=pcall(D.playEffects,v,fx)
      if not ok then D.log('ERR view effects %s',tostring(why)) end
    end
  end
end

function D.view_update()
  local v = D.view
  if not v then return end
  local now = love.timer.getTime()
  if not (v.P.on and D.coop()) or D.cfg.view == 'off' then D.view_close(); return end
  -- When the deck closes, the table catches up with the latest data received
  if not v.deck and v.later then
    v.snap, v.later = v.later, nil
    local ok, err = pcall(D.copy_apply, v)
    if not ok then D.log('ERR copy later %s', tostring(err)) end
  end
  -- Their deck changed while this window was open: request it again once they finish drawing
  if v.deck and v.deck_built and v.deckStale and now - v.deckStale > 0.7 then
    v.deckStale, v.deck_built, v.watch_t = nil, nil, 0
  end
  if now - v.watch_t > 3 then
    v.watch_t = now
    D.send({t = 'watch', to = v.P.uid, on = 1, deck = (v.deck and not v.deck_built) and 1 or 0})
  end
  if v.deck then
    -- the deck window closed by the game's own Esc: back to the copy
    if not v.showing and G.OVERLAY_MENU ~= v.box then
      v.deck = false
      D.send({t = 'watch', to = v.P.uid, on = 1, deck = 0})
    elseif v.dirty then
      v.dirty = nil
      D.view_show()
    end
  end
  if v.info and G.OVERLAY_MENU~=v.info then v.info=nil end
  local ok, err = pcall(D.copy_frame, v)
  if not ok then D.log('ERR copy frame %s', tostring(err)) end
end

-- A read-only hand summary, built solely from the watched player's data.
G.FUNCS.duo_peer_info=function()
  local v=D.view
  if not v or v.deck or G.OVERLAY_MENU then return end
  local hands=v.snap and v.snap.duoHands
  local rows={vrow({vtext(DUO_T('Poker hands  /  ')..(D.v11 and D.v11.name(v.P) or DUO_T('P')..tostring(v.P.slot)),0.50,G.C.GOLD)},0.12)}
  if type(hands)=='table' then
    local remote={}
    for _,key in ipairs({'Flush Five','Flush House','Five of a Kind','Straight Flush','Four of a Kind','Full House','Flush','Straight','Three of a Kind','Two Pair','Pair','High Card'}) do
      local h=hands[key]
      if type(h)=='table' then
        remote[key]={visible=true,level=math.max(1,tonumber(h.level) or 1),played=tonumber(h.played) or 0,
          chips=tonumber(h.chips) or '?',mult=tonumber(h.mult) or '?'}
        local ok,row=with_game(setmetatable({hands=remote},{__index=G.GAME}),function()
          return create_UIBox_current_hand_row(key,false)
        end)
        if ok and row then rows[#rows+1]=row else D.log('ERR remote hand row %s',tostring(row)) end
      end
    end
  end
  if #rows==1 then rows[2]=vrow({vtext(DUO_T('Waiting for partner\'s data'),0.36)}) end
  local panel={n=G.UIT.C,config={align='cm',padding=0.045,colour=G.C.CLEAR},nodes=rows}
  G.FUNCS.overlay_menu{definition=create_UIBox_generic_options({contents={panel},back_func='duo_view_close'})}
  v.info=G.OVERLAY_MENU
end

-- keys while a copy shows: Esc / B close, D / Y deck
local orig_keypressed_copy = love.keypressed
love.keypressed = function(key, ...)
  if D.view and not D.join_edit then
    if key == 'escape' then G.FUNCS.duo_view_close(); return end
    if key == 'd' then G.FUNCS.duo_view_deck(); return end
  end
  return orig_keypressed_copy(key, ...)
end
local orig_gamepadpressed_copy = love.gamepadpressed
love.gamepadpressed = function(joystick, button, ...)
  if D.view and D.pad_allowed(joystick) then
    if button == 'b' then G.FUNCS.duo_view_close(); return end
    if button == 'y' then G.FUNCS.duo_view_deck(); return end
  end
  return orig_gamepadpressed_copy(joystick, button, ...)
end

------------------------------------------------------------ play button
-- Tell the partner a hand is coming the moment Play is pressed: the score is only
-- known ~3 s later (after the cards are dealt into play). With 'pl' sent at scoring
-- time the partner could close its won round in between and miss this hand (found by
-- run_restart.ps1: host 230 vs guest 202).
local orig_play_cards = G.FUNCS.play_cards_from_highlighted
G.FUNCS.play_cards_from_highlighted = function(e)
  if D.active and in_run() and G.GAME.facing_blind then D.send({t = 'pl', r = G.GAME.round}) end
  return orig_play_cards(e)
end

local orig_can_play = G.FUNCS.can_play
G.FUNCS.can_play = function(e)
  orig_can_play(e)
  if D.coop() and (G.GAME.current_round.hands_left < 1 or (D.playedHere() and G.GAME.chips - G.GAME.blind.chips >= 0)) then
    e.config.colour = G.C.UI.BACKGROUND_INACTIVE
    e.config.button = nil
  end
end

------------------------------------------------------------ new run
-- Shared deck mode: only the host starts runs; the guest follows. The guest may open the
-- Play menu to look at decks, stakes and challenges; starting or continuing from it is
-- refused here (every way out of that menu goes through start_run).
local function guest_locked()
  return D.active and D.role == 'guest' and D.shared_deck() and not D.net_action
end

-- Play / Continue / a challenge in that menu: say no and keep the menu open
for _, name in ipairs({'start_setup_run', 'start_challenge_run'}) do
  local orig = G.FUNCS[name]
  G.FUNCS[name] = function(e, ...)
    if guest_locked() then
      if e then e.disable_button = nil end
      D.toast(L('host_starts'))
      D.log('BLOCKED %s', name)
      return
    end
    return orig(e, ...)
  end
end

local orig_start_run = G.FUNCS.start_run
G.FUNCS.start_run = function(e, args)
  if guest_locked() then D.toast(L('host_starts')); return end
  D.reset_run_state()
  local cont = args and args.savetext
  if D.active and not cont then D.send({t = 'new'}) end
  D.log('start_run continue=%s', tostring(cont ~= nil))
  return orig_start_run(e, args)
end

------------------------------------------------------------ save / continue
-- The co-op state of a run lives in G.GAME.duo, so it is in every save the game makes
-- (save_run serialises G.GAME) and comes back with "Continue":
--   id     run id, the same on both sides (the host makes it, the guest takes it)
--   rid, mine, theirs, target   score split of the current round
--   known  secret hands the partner found
local orig_save_run = save_run
function save_run()
  pcall(function()
    if not (G.GAME and in_run()) then return end
    local s = G.GAME.duo or {}
    G.GAME.duo = s
    local r = D.rounds[G.GAME.round]
    s.best10=r and r.best or nil
    s.n10=r and r.n or nil
    s.rid = G.GAME.round
    s.mine = r and (r.mine + (r.unsent or 0)) or 0
    s.theirs = r and D.theirs(r) or 0
    -- each player's part, so a continue can merge their totals again one by one
    local by = {}
    if r then for uid, x in pairs(r.p) do if uid ~= '?' then by[uid] = x.theirs end end end
    s.theirs_by = by
    s.target = r and r.target or nil
    s.known=nil
  end)
  return orig_save_run()
end

local function restore_from_save()
  local s = G.GAME.duo
  if not (s and s.id) then
    G.GAME.duo = {id = D.new_id()}
    D.log('RESUME old save without co-op state, new id %s', G.GAME.duo.id)
    return
  end
  if s.rid then
    local r = D.R(s.rid)
    r.best,r.n=s.best10,s.n10
    r.mine, r.target = s.mine or 0, s.target
    if s.theirs_by then
      for uid, n in pairs(s.theirs_by) do D.RP(r, uid).theirs = n end
    elseif (s.theirs or 0) ~= 0 then
      -- a 0.6 save: one lump for "the partner"; the first total that arrives replaces it
      D.RP(r, '?').theirs = s.theirs
    end
  end
  D.localSecrets(s.known)
  s.known=nil
  if D.role == 'guest' then
    D.host_boss = {ante = G.GAME.round_resets.ante, key = G.GAME.round_resets.blind_choices.Boss}
  end
  D.log('RESUME id=%s round=%s ante=%s state=%s mine=%s theirs=%s', tostring(s.id), tostring(G.GAME.round),
    tostring(G.GAME.round_resets.ante), tostring(G.STATE), num(s.mine), num(s.theirs))
end

local orig_game_start_run = Game.start_run
function Game:start_run(args)
  if D.forced_back then
    self.GAME.viewed_back = Back(G.P_CENTERS[D.forced_back])
    D.forced_back = nil
  end
  orig_game_start_run(self, args)
  if args and args.savetext then
    restore_from_save()
    D.resumed_at = love.timer.getTime()
  else
    -- a new run: the guest takes the host's id, the host makes one
    local HS = D.role == 'guest' and D.host_sync()
    G.GAME.duo = {id = D.pending_id or (HS and HS.inrun and HS.id)
      or D.new_id()}
    D.new_runs = (D.new_runs or 0) + 1
    D.pending_id = nil
    if D.args.test_orbital then
      -- test: guest Small = Orbital Tag and a Double Tag to start with; host Small = Double
      -- Tag, so the host's Double copies the guest's Orbital when it arrives (+3 +3)
      if D.role == 'guest' then
        G.GAME.round_resets.blind_tags.Small = 'tag_orbital'
        G.E_MANAGER:add_event(Event({func = function() add_tag(Tag('tag_double')); return true end}))
      else
        G.GAME.round_resets.blind_tags.Small = 'tag_double'
      end
    elseif D.args.test_tags then
      -- test: Charm Tag on the Small blind, and a Double Tag to start with
      G.GAME.round_resets.blind_tags.Small = 'tag_charm'
      G.E_MANAGER:add_event(Event({func = function() add_tag(Tag('tag_double')); return true end}))
    end
  end
  D.log('START deck=%s stake=%s id=%s continue=%s', G.GAME.selected_back.effect.center.key, tostring(G.GAME.stake),
    tostring(G.GAME.duo.id), tostring(args and args.savetext ~= nil))
  D.sent_sync = nil
  if args and args.savetext then D.send_tot(true) end
end

function D.saved_game()
  local ok, t = pcall(function()
    local raw = get_compressed(G.SETTINGS.profile .. '/save.jkr')
    return raw and STR_UNPACK(raw)
  end)
  return ok and t or nil
end
local function saved_id(t) return t and t.GAME and t.GAME.duo and t.GAME.duo.id end

-- Starting a run from code is only safe once the main menu is fully up: during the
-- splash the game's own menu setup still runs and left a continued run paused
-- (found by run_restart.ps1: the host resumed 2.5 s after start and never moved).
local function menu_ready()
  local now = love.timer.getTime()
  if G.STAGE == G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not G.screenwipe then
    D.menu_seen = D.menu_seen or now
    return now - D.menu_seen > 1.5
  end
  D.menu_seen = nil
  return false
end
-- same check with its own timer, for the language test
function D.lang_menu_ready()
  local now = love.timer.getTime()
  if G.STAGE == G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not G.screenwipe then
    D.lang_seen = D.lang_seen or now
    return now - D.lang_seen > 1.5
  end
  D.lang_seen = nil
  return false
end

local function find_challenge(id)
  if not id or id == '-' then return nil end
  for _, c in ipairs(G.CHALLENGES) do if c.id == id then return c end end
end

-- Guest: be in the host's run. Continue our own save of it if we have one, otherwise
-- (shared decks) start a new run with the host's deck; the blind screen adoption then
-- brings it to the host's ante and blinds.
local function guest_reconcile_run()
  local H = D.host_sync()
  if not (H and H.inrun and H.id ~= '-') or G.screenwipe then return end
  local now = love.timer.getTime()
  if now < (D.reconcile_t or 0) then return end
  local my_id = D.run_id()
  if my_id == H.id then return end
  if in_run() and not D.shared_deck() then
    -- own decks: the run we play is our side of the host's run
    G.GAME.duo.id = H.id
    D.log('JOIN own run to id=%s', H.id)
    return
  end
  if not in_run() and not menu_ready() then return end
  D.reconcile_t = now + 6
  local saved = D.saved_game()
  if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
  if saved_id(saved) == H.id and not in_run() then
    D.log('RESUME follow id=%s', H.id)
    D.net_action = true
    G.FUNCS.start_run(nil, {savetext = saved})
    D.net_action = false
  elseif D.shared_deck() then
    if not G.P_CENTERS[H.dk] then D.log('ERR unknown deck %s', tostring(H.dk)); return end
    D.log('RUN follow id=%s deck=%s stake=%s challenge=%s (mine %s, save %s)', H.id, H.dk, tostring(H.sk),
      tostring(H.ch), tostring(my_id), tostring(saved_id(saved)))
    D.pending_id = H.id
    D.forced_back = H.dk
    D.net_action = true
    G.FUNCS.start_run(nil, {stake = H.sk or 1, challenge = find_challenge(H.ch), seed = D.args.seed})
    D.net_action = false
  elseif not D.own_start_told then
    D.own_start_told = true
    D.toast(L('own_start'))
  end
end

-- Host just (re)started and sits in the main menu while the guest is in a run: continue
-- our save of that run, once per connection (so going to the menu on purpose works).
local function host_reconcile_run()
  -- any guest that is in a run
  local P
  for _, x in ipairs(D.others()) do
    if x.sync and x.sync.inrun then P = x.sync; break end
  end
  if D.auto_resume_tried or not (P and P.inrun) or in_run() or G.screenwipe then return end
  if not menu_ready() then return end
  D.auto_resume_tried = true
  local saved = D.saved_game()
  if saved_id(saved) == P.id then
    if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
    D.log('RESUME auto id=%s', P.id)
    D.toast(L('resume'))
    G.FUNCS.start_run(nil, {savetext = saved})
  else
    D.log('RESUME none: guest id=%s save id=%s', tostring(P.id), tostring(saved_id(saved)))
    D.toast(L('other_run'))
  end
end

------------------------------------------------------------ round flow
-- Busy = an animation or effect is queued. The game keeps a few
-- non-blocking watcher events in the queue forever; those don't count.
function D.busy()
  for _, ev in ipairs(G.E_MANAGER.queues.base) do
    if ev.blocking ~= false then return true end
  end
  return false
end

local function idle()
  return G.STATE == G.STATES.SELECTING_HAND and G.STATE_COMPLETE and G.play and #G.play.cards == 0
    and not D.own_easing and not D.usingCard() and not D.busy()
end
D.idle = idle

local function end_round_now(r, why)
  D.release_wait()
  r.ended = true
  D.log('force_end r=%d why=%s', G.GAME.round, why)
  G.STATE = G.STATES.NEW_ROUND
  G.STATE_COMPLETE = false
end

-- Own score has finished counting into the total: now tell the partner.
-- Always called before a round status goes out, so 'sc' arrives before 'st'.
function D.flush_score(rid)
  local r = D.R(rid)
  -- a hand that scored 0 (debuffed, The Flint) still goes out: it clears the partner's 'pl'
  if r.unsent == nil then return end
  r.mine = r.mine + r.unsent
  D.send({t = 'sc', r = rid, a = num(r.unsent)})
  D.log('FLUSH r=%d a=%s chips=%s mine=%s theirs=%s', rid, num(r.unsent), num(G.GAME.chips), num(r.mine), num(D.theirs(r)))
  r.unsent = nil
  r.flush_t = love.timer.getTime()
end

local function apply_pending(r, rid)
  for uid, x in pairs(r.p) do
    if x.pending ~= 0 then
      add_chips(x.pending)
      x.theirs = x.theirs + x.pending
      D.log('apply r=%d +%s from=%s chips=%s', rid, num(x.pending), uid, num(G.GAME.chips))
      x.pending = 0
    end
  end
  local ui = G.HUD and G.HUD:get_UIE_by_ID('chip_UI_count')
  if ui then ui:juice_up() end
  play_sound('chips2', 1.1, 0.5)
end

local function round_update()
  local rid = G.GAME.round
  local r = D.R(rid)
  local now = love.timer.getTime()

  -- own count landed: its ease event is gone from the queue (not a timer: the game
  -- pauses events while paused). After 60 s give up waiting; points added then still
  -- land, add_chips shifts the running count.
  local cap = D.args.test_old_ease and 20 or 60
  if D.own_easing and (#chips_eases() == 0 or now - D.own_ease_t > cap) then
    if #chips_eases() > 0 then D.log('EASE still running after %d s, flushing', cap) end
    D.own_easing = false
    D.flush_score(rid)
  end
  local someone_in = false
  for _, P in ipairs(D.others()) do if P.phase == 'round' and P.round == rid then someone_in = true end end
  if D.want_tot and someone_in then
    D.want_tot = nil
    D.send_tot(true)
  end
  if D.usingCard() and G.STATE~=G.STATES.NEW_ROUND then return end
  D.apply_tot()

  local s, S = G.STATE, G.STATES
  local in_round = s == S.SELECTING_HAND or s == S.DRAW_TO_HAND or s == S.HAND_PLAYED or s == S.PLAY_TAROT
  if D.v11 then D.v11.goalApply(r) end
  if in_round and D.pending(r) ~= 0 and not D.own_easing and G.GAME.facing_blind then
    apply_pending(r, rid)
  end

  -- Round over on this side (own hand won, or forced): tell the partner.
  if s == S.NEW_ROUND and not r.reported then
    r.reported = true
    D.own_easing = false
    D.flush_score(rid)
    -- points that arrived while our own count was still running: the round can end in
    -- the same frame that count lands, before the in-round branch above ran (found with
    -- Fast Score: host 171 vs guest 156)
    if D.pending(r) ~= 0 then apply_pending(r, rid) end
    local won = G.GAME.chips - G.GAME.blind.chips >= 0
    if not r.my_status then
      r.my_status = won and 'done' or 'out'
      D.send({t = 'st', r = rid, s = r.my_status})
    end
    r.endTotal,r.endGoal=G.GAME.chips,G.GAME.blind.chips
    if D.v11 and G.GAME.duo then D.v11.finish(r) end
    if won and D.winRecord then D.winRecord(r) end
    D.log('RE r=%d chips=%s target=%s mine=%s theirs=%s won=%s', rid, num(G.GAME.chips),
      num(G.GAME.blind.chips), num(r.mine), num(D.theirs(r)), tostring(won))
  end

  if s ~= S.SELECTING_HAND or r.ended or not idle() then return end
  local won = G.GAME.chips - G.GAME.blind.chips >= 0
  local out = G.GAME.current_round.hands_left < 1 or r.deck_out
  if won and not D.playedHere() and not out then
    D.wait_text='first_hand_pending'
    return
  end
  if D.wait_text=='first_hand_pending' then D.wait_text=nil end
  local status = won and 'done' or (out and 'out') or nil
  D.flush_score(rid)
  if status and r.my_status ~= status then
    r.my_status = status
    D.send({t = 'st', r = rid, s = status})
  end
  if not r.my_status then return end
  -- every other player: finished too (or gone)
  local all_ok = true
  local behind_wait = false
  local waiting_for = nil
  for _, P in ipairs(D.others(true)) do
    local x = D.RP(r, P.uid)
    local ps = x.status
    local gone = P.phase == 'over' or (P.round and P.round > rid and P.phase ~= 'menu')
    -- left the game (connection lost) 90 s ago: don't wait for it any more
    local left = not P.on and P.off_since and now - P.off_since > 90
    -- not in this round at all (e.g. continued an older save): don't wait forever, the
    -- blind screen lines everybody up again afterwards
    local away = not (P.on and P.phase == 'round' and P.round == rid)
    if away and not x.playing then x.away_since = x.away_since or now else x.away_since = nil end
    -- a player behind us (continued an older save) comes into this blind on its blind
    -- screen (align_blinds / peer_ready): wait for it, up to two minutes (in the menu =
    -- restarting: it continues its save and comes back the same way); a lost connection:
    -- 90 s for the window to come back
    local behind = P.on and (P.phase == 'menu' or (P.round and P.round < rid and P.phase ~= 'over'))
    local limit = behind and 120 or (P.on and 4 or 90)
    local lost = x.away_since and now - x.away_since > limit
    if (behind or not P.on) and x.away_since then behind_wait = true end
    local ok = (r.my_status == 'done' and ps) or (r.my_status == 'out' and ps == 'out') or gone or left or lost
    if not ok then all_ok = false; waiting_for = waiting_for or P end
  end
  local two = D.two_players()
  if behind_wait then D.wait_text = L(two and 'wait_partner' or 'wait_others') end
  if all_ok then
    end_round_now(r, 'others done')
  else
    -- input stays free (jokers, consumables, run info); only Play is off (can_play)
    D.wait_text = L((r.my_status == 'done' and 'won_wait' or 'out_wait') .. (two and '' or '_n'))
  end
end

-- Duo V10: peer telemetry and safe checkpoints
do
  local words={shop='In shop',blind='Ready',blind_wait='Preparing',eval='Cashing out',over='Over',pack='In a pack',use='Using card',play='Scoring',discard='Discarding',wait='Waiting',round='Playing',menu='Menu',watch='Watching'}
  local function state(ph,r)
    local s,S=G.STATE,G.STATES
    if D.is_pack_state(s) or D.pack_open then return 'pack' end
    if D.usingCard() then return 'use' end
    if ph~='round' then return ph end
    if s==S.HAND_PLAYED or D.own_easing then return 'play' end
    if s==S.DISCARD_CARDS or r.discardUntil and r.discardUntil>love.timer.getTime() then return 'discard' end
    if D.view then return 'watch' end
    return r.my_status and 'wait' or 'round'
  end
  local discard=G.FUNCS.discard_cards_from_highlighted
  if discard then
    G.FUNCS.discard_cards_from_highlighted=function(...)
      if D.coop() then D.R(G.GAME.round).discardUntil=love.timer.getTime()+.6 end
      return discard(...)
    end
  end
  function D.partnerStatus(p)
    if not p.on then return DUO_T('Offline') end
    if p.version and p.version~=D.VERSION then return DUO_T('Different version') end
    local w = words[p.live and p.live.s] or words[p.phase]
    return w and DUO_T(w) or DUO_T('Partner')
  end
  function D.readLive(P,m)
    if not words[m.s] or not tonumber(m.r) then return end
    P.live=m
    local n=tonumber(m.n)
    local best=tonumber(m.b)
    if in_run() and m.id==D.run_id() and tonumber(m.r)==G.GAME.round and n and n>=0 and n<=999 and best and best>=0 and best<math.huge then
      local x=D.RP(D.R(m.r),P.uid)
      if m.bo=='1' then D.R(m.r).goalOff=true end
      x.n,x.best=n,best
    end
  end
  function D.winRecord(r)
    local g=G.GAME
    if not D.coop() or not D.two_players() or not D.duoReady(r) or g.chips<g.blind.chips then return end
    local p=D.others()[1]
    if not p or not g.duo or not r.p[p.uid] then return end
    g.duo.clear10={rid=g.round,goal=g.blind.chips,own=r.mine,other=r.p[p.uid].theirs,peer=p.uid,
      ante=r.ante10 or g.round_resets.ante,od=r.od10 or g.blind_on_deck}
    r.wonAt=love.timer.getTime()
    D.log('V10 cleared round=%d',g.round)
  end
  local function recover(p,r,g,m)
    if not m or G.screenwipe or G.SETTINGS.paused or m.id~=D.run_id() or m.uid~=D.uid or not D.playedHere() or not D.idle() or D.view or G.OVERLAY_MENU then return end
    if tonumber(m.cr)~=g.round or tonumber(m.ca)~=g.round_resets.ante or m.co~=g.blind_on_deck or tonumber(m.cg)~=g.blind.chips then return end
    if not (tonumber(m.r)==g.round and (m.ph=='shop' or m.ph=='blind' or m.ph=='eval') or tonumber(m.r)==g.round+1 and m.ph=='round') then return end
    local own,other=tonumber(m.cm),tonumber(m.ct)
    if not own or not other or own<0 or other<0 or own>=math.huge or other>=math.huge or own+other<g.blind.chips then return end
    if r.unsent or r.ended or r.reported or r.recovered or r.mine~=other or D.pending(r)~=0 then return end
    local x=D.RP(r,p.uid)
    if x.theirs>own or g.chips~=r.mine+x.theirs then return end
    x.pending=own-x.theirs
    x.played,x.playing,x.status=true,nil,'done'
    r.recovered=true
    D.log('V10 recovered round=%d delta=%s',g.round,num(x.pending))
    D.toast(DUO_T('Blind recovered'))
  end
  function D.tick10(ph)
    if not D.coop() or not D.run_id() then return end
    if D.rejoin10 then D.toast(DUO_T('Reconnected'));D.rejoin10=nil end
    local g=G.GAME
    local r=D.R(g.round)
    local now=love.timer.getTime()
    local s=state(ph,r)
    local n=g.current_round.hands_played or 0
    if ph=='round' and g.facing_blind and not r.reported then
      r.od10,r.ante10=g.blind_on_deck,g.round_resets.ante
      r.n=n
    end
    if D.view and D.view.auto10 and (ph~='round' or r.ended or r.reported) then D.view_close() end
    if D.cfg.auto10=='on' and ph=='round' and r.my_status=='out' and not r.autoTried and D.canWatchDeck() and D.idle() then
      for _,p in ipairs(D.others()) do
        local x=r.p[p.uid]
        if p.phase=='round' and p.round==g.round and not (x and x.status) then
          r.autoTried=true
          D.view_open(p)
          if D.view then D.view.auto10=true end
          break
        end
      end
    end
    local safe=not G.OVERLAY_MENU and not G.screenwipe and not G.SETTINGS.paused and not D.view and not D.usingCard()
      and not D.own_easing and not r.unsent and not D.pack_open and not D.is_pack_state(G.STATE) and G.STATE_COMPLETE
      and ((ph=='round' and D.idle() and not r.ended and not r.reported and D.pending(r)==0 and g.current_round.hands_left>0)
        or (ph=='blind' and G.blind_select and not D.busy()) or (G.STATE==G.STATES.SHOP and G.shop and not D.busy()))
    local c=g.duo.clear10 or {}
    local m={t='live',id=D.run_id(),r=g.round,s=s,ph=ph,n=r.n or 0,b=num(r.best or 0),a=g.round_resets.ante,o=g.blind_on_deck,
      ready=safe and 1 or 0,m=num(r.mine),v=num(D.theirs(r)),cr=c.rid,ca=c.ante,co=c.od,cg=c.goal,cm=c.own,ct=c.other,uid=c.peer}
    m.bo=D.v11 and D.v11.goalOff(r) or 0
    local key=table.concat({m.id,m.r,s,ph,m.n,m.b,m.a,m.o or '-',m.ready,m.m,m.v,c.rid or '-',m.bo},'|')
    if D.last10~=key or now>(D.next10 or 0) then
      D.last10,D.next10=key,now+3
      D.send(m)
    end
    if not D.two_players() then return end
    local p=D.others()[1]
    if not p or p.version~=D.VERSION then return end
    local z=p.live
    if not p.sync or p.sync.id~=m.id then return end
    if ph=='round' and g.facing_blind and not D.usingCard() then recover(p,r,g,z) end
    if not safe or not z or z.ready~='1' or z.id~=m.id or z.ph~=ph or tonumber(z.r)~=g.round or tonumber(z.a)~=m.a or z.o~=m.o then return end
    if ph=='round' and (z.m~=m.v or z.v~=m.m or g.chips~=r.mine+D.theirs(r) or g.chips>=g.blind.chips) then return end
    local checkpoint=table.concat({m.id,g.round,m.a,m.o or '-',ph,m.m,m.v,m.n,z.n or '-'},'|')
    if r.saved10~=checkpoint and not G.F_NO_SAVING then
      save_run()
      if D.v11 then D.v11.backup(m,z,p) end
      r.saved10=checkpoint
      D.log('V10 checkpoint %s',checkpoint)
    end
  end
end


function D.update(dt)
  D.net_update()
  if not G.STAGE then return end
  local now = love.timer.getTime()
  if D.role and now - (D.win_t or 0) > 2 then D.win_t = now; D.track_window() end
  if D.test_pause_next then
    D.log('TESTPAUSE on r=%d for %ds target=%s eases=%d', D.test_pause_next.r, D.args.test_pause,
      num(D.test_pause_next.target), #D.chips_eases())
    D.test_pause_next = nil
    D.test_pause = now + D.args.test_pause
    G.SETTINGS.paused = true
  end
  if D.test_pause and now > D.test_pause then
    D.test_pause = nil
    G.SETTINGS.paused = false
    D.log('TESTPAUSE off chips=%s', num(G.GAME and G.GAME.chips))
  end
  D.perf_update(dt)
  D.profile_update()
  if now - (D.leak_t or 0) > 10 then
    D.leak_t = now
    local ok, err = pcall(D.sweep_ui_leaks)
    if not ok then D.log('ERR leak sweep %s', tostring(err)) end
  end
  -- shop opened: the round's screens are gone, sweep what they left behind
  local in_shop = G.STATE == G.STATES.SHOP
  if in_shop and not D.was_shop then pcall(D.sweep_orphans) end
  D.was_shop = in_shop

  -- No partner while out of hands (or won) in a round: finish the round as a solo game
  -- would, but only once co-op is off or the partner stayed away for 90 s. A crashed
  -- window comes back (restart, or the host reopens the guest) and continues its save;
  -- ending the round at once lost whole runs (found by run_restart.ps1).
  if D.active or not D.role then D.alone_since = nil end
  if not D.active and in_run() and G.STATE == G.STATES.SELECTING_HAND and G.STATE_COMPLETE then
    local r = D.rounds[G.GAME.round]
    local stuck = G.GAME.current_round.hands_left < 1 or G.GAME.chips - G.GAME.blind.chips >= 0 or (r and r.deck_out)
    if stuck and #G.play.cards == 0 and not D.usingCard() and not D.busy() then
      if D.role then
        D.alone_since = D.alone_since or now
        D.wait_text = L('lost_conn')
      end
      if not D.role or now - D.alone_since > 90 then
        D.log('solo end r=%d (partner away %ds)', G.GAME.round, D.alone_since and math.floor(now - D.alone_since) or 0)
        D.alone_since, D.wait_text = nil, nil
        G.STATE = G.STATES.NEW_ROUND; G.STATE_COMPLETE = false
      end
    end
  end

  -- "Play together": a guest window may still be running from before (the host
  -- restarted). Give it a moment to reconnect before opening a second one.
  if D.launch_at and now > D.launch_at then
    D.launch_at = nil
    D.launched = D.launched or {}
    for k = 2, D.cfg.windows do
      if D.local_window_on(k) then D.log('launch %d skipped: already connected', k)
      else D.launched[k] = {}; D.launch_guest(k) end
    end
  end
  -- A guest window we opened is gone (crashed or closed) and doesn't come back: open it
  -- again; it continues the run by itself. Once per loss.
  if D.role == 'host' and D.launched and not D.launch_at then
    for k, w in pairs(D.launched) do
      if D.local_window_on(k) then
        w.lost_at, w.relaunched = nil, nil
      else
        w.lost_at = w.lost_at or now
        if not w.relaunched and now - w.lost_at > 10 then
          w.relaunched = true
          D.log('RELAUNCH guest %d after %ds without it', k, math.floor(now - w.lost_at))
          D.launch_guest(k)
        end
      end
    end
  end

  if not D.active then return end
  local ph = phase()
  local rid = G.GAME and G.GAME.round or 0
  local ante = G.GAME and G.GAME.round_resets and G.GAME.round_resets.ante or 0
  local od = G.GAME and G.GAME.blind_on_deck or '-'
  local key = ph .. ':' .. rid .. ':' .. ante .. ':' .. od
  if key ~= D.sent_phase then
    D.sent_phase = key
    D.send({t = 'ph', p = ph, r = rid, a = ante, o = od})
  end
  D.send_sync(ph)
  local okv, errv = pcall(D.view_serve)
  if not okv then D.log('ERR view serve %s', tostring(errv)) end
  okv, errv = pcall(D.view_update)
  if not okv then D.log('ERR view %s', tostring(errv)); D.view = nil end
  if D.role == 'guest' then guest_reconcile_run() else host_reconcile_run() end
  if not in_run() then return end

  -- safety net: a run we continued must not stay paused with no menu open
  if D.resumed_at and now - D.resumed_at < 30 then
    if G.SETTINGS.paused and not G.OVERLAY_MENU and not G.screenwipe then
      D.paused_since = D.paused_since or now
      if now - D.paused_since > 3 then
        G.SETTINGS.paused = false
        D.paused_since = nil
        D.log('UNPAUSE after continue')
      end
    else
      D.paused_since = nil
    end
  end

  -- Blind select state with no blind screen: after continuing inside a pack that a tag
  -- opened on the blind screen, closing the pack returns to BLIND_SELECT with
  -- STATE_COMPLETE already set, so the game never draws the screen (found by
  -- run_restart.ps1, host killed while a Meteor pack from the partner's tag was open).
  -- Let the game build it again.
  if G.STATE == G.STATES.BLIND_SELECT and G.STATE_COMPLETE and not G.blind_select and not G.screenwipe
    and not D.busy() then
    D.noscreen_since = D.noscreen_since or now
    if now - D.noscreen_since > 2 then
      D.noscreen_since = nil
      D.log('REBUILD blind screen (state complete, no screen)')
      G.STATE_COMPLETE = false
    end
  else
    D.noscreen_since = nil
  end

  pcall(D.bank_update)
  pcall(D.used_repair_update)
  if not D.mods_logged then
    D.mods_logged = true
    local ok, l = pcall(D.mods_list)
    D.log('MODS %s glass=%s', ok and l or ('ERR ' .. tostring(l)), tostring(G.P_CENTERS.b_duoglass_glass ~= nil))
  end
  if D.useGuard and not D.busy() and not G.TAROT_INTERRUPT then D.useGuard=nil end
  local good10,err10=pcall(D.tick10,ph)
  if not good10 and not D.bad10 then D.bad10=true;D.log('ERR V10 %s',tostring(err10)) end
  D.run_pending_nbc()
  D.reroll_update()
  peer_tags_update()
  align_blinds()
  if D.role == 'guest' then
    guest_actions()
  elseif D.wish then
    -- show the guest's wish on our blind screen: pulse the button it pressed
    -- a wish sent while we are still in the shop (the guest got to its blind screen first)
    -- or while our blind screen is being built waits for the screen (bot run: the host
    -- was in the shop when the guest's Boss wish came, and it was dropped)
    if (ph ~= 'blind' and ph ~= 'blind_wait' and ph ~= 'shop') or not D.wish_valid(D.wish) then
      D.wish = nil
    elseif ph ~= 'blind' then
      -- screen not up yet
    elseif now - (D.wish.pulse or 0) > 0.8 then
      D.wish.pulse = now
      local ok, err = pcall(function()
        local opt = G.blind_select_opts and G.blind_select_opts[string.lower(D.wish.d)]
        if not opt then return end
        local els = {}
        if D.wish.a == 'sel' then
          els[1] = opt:get_UIE_by_ID('select_blind_button')
        else
          -- the skip button has no id (create_UIBox_blind_tag): find it by its button,
          -- and pulse the tag next to it ('tag_Small' / 'tag_Big') too
          els[1] = D.find_uie(opt.UIRoot, function(n) return n.config and n.config.button == 'skip_blind' end)
          els[2] = opt:get_UIE_by_ID('tag_' .. D.wish.d)
        end
        local found = 0
        for _, el in pairs(els) do el:juice_up(0.25, 0.25); found = found + 1 end
        if not D.wish.logged then
          D.wish.logged = true
          D.log('WISH pulse a=%s found=%d', D.wish.a, found)
        end
      end)
      if not ok then D.log('ERR wish pulse %s', tostring(err)) end
    end
  end
  if G.GAME.facing_blind or G.STATE == G.STATES.NEW_ROUND then round_update() end
end

------------------------------------------------------------ windows
-- The game keeps its own screen mode and monitor in settings.jkr (per window: the
-- second window has its own save identity) and restores them at start. Anything we do
-- to the window goes through G.SETTINGS.WINDOW too, so the game's video settings
-- always show the real mode.
local WIN_FILE = 'duo_window.txt'

-- Where window k (1 = host) goes: two windows = screen halves, 3-4 = quarters
-- (q1 top left, q2 top right, q3 bottom left, q4 bottom right). host_side picks the
-- host's half / top quarter; the guests fill the rest in order.
function D.place_of(k)
  if D.cfg.windows <= 2 then
    if k == 1 then return D.cfg.host_side == 'left' and 'left' or 'right' end
    return D.guest_side()
  end
  local order = D.cfg.host_side == 'left' and {'q1', 'q2', 'q3', 'q4'} or {'q2', 'q1', 'q3', 'q4'}
  return order[k] or 'q4'
end
-- this window's place ("Play together" windows only)
function D.my_place() return D.place_of(D.role == 'guest' and (D.slot or 2) or 1) end

-- Put the window on its half or quarter of the monitor it is on, windowed.
function D.arrange(side)
  if G.SETTINGS.WINDOW.screenmode ~= 'Windowed' then
    G.SETTINGS.WINDOW.screenmode = 'Windowed'
    G:save_settings()
  end
  local _, _, disp = love.window.getPosition()
  disp = disp or 1
  local dw, dh = love.window.getDesktopDimensions(disp)
  local w, h = math.floor(dw / 2), dh - 80
  local x, y = side == 'right' and w or 0, 30
  local q = tonumber(side and side:match('^q(%d)$') or '')
  if q then
    -- title bars: ~30 px each
    h = math.floor((dh - 80) / 2) - 30
    x = (q == 2 or q == 4) and w or 0
    y = (q >= 3) and (30 + h + 30) or 30
  end
  love.window.updateMode(w, h, {fullscreen = false, x = x, y = y, display = disp})
  if love.resize then love.resize(love.graphics.getDimensions()) end
  D.arranged = side
  D.log('arrange %s %dx%d at %d,%d display %d', side, w, h, x, y, disp)
end

-- Last windowed position and size of this window: "x y w h display".
local function load_win()
  local s = love.filesystem.read(WIN_FILE)
  if not s then return end
  local x, y, w, h, d = s:match('(-?%d+) (-?%d+) (%d+) (%d+) (%d+)')
  if not x then return end
  return {x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h), d = tonumber(d)}
end

-- Called every couple of seconds while in co-op: remember where a windowed window sits.
function D.track_window()
  if G.SETTINGS.WINDOW.screenmode ~= 'Windowed' or love.window.getFullscreen() then return end
  local x, y, d = love.window.getPosition()
  local w, h = love.window.getMode()
  local s = string.format('%d %d %d %d %d', x, y, w, h, d or 1)
  if s ~= D.saved_win then
    D.saved_win = s
    love.filesystem.write(WIN_FILE, s .. '\n')
  end
end

-- Window placement at co-op start.
-- 'keep': fullscreen / borderless stays where the game put it (its own settings);
--   windowed goes back to its saved spot, or to a half when nothing is saved.
-- 'halves': always a half. A second window whose settings were just copied from the
--   first one also gets a half, so the two don't start on top of each other.
function D.place(side)
  local mode = G.SETTINGS.WINDOW.screenmode
  if D.cfg.layout ~= 'halves' and not D.fresh_profile then
    if mode ~= 'Windowed' then
      D.log('place keep %s display %s', mode, tostring(G.SETTINGS.WINDOW.selected_display))
      return
    end
    local s = load_win()
    if s and s.d <= love.window.getDisplayCount() then
      love.window.updateMode(s.w, s.h, {fullscreen = false, x = s.x, y = s.y, display = s.d})
      if love.resize then love.resize(love.graphics.getDimensions()) end
      D.log('place restore %dx%d at %d,%d display %d', s.w, s.h, s.x, s.y, s.d)
      return
    end
  end
  D.arrange(side)
end

-- Local guest window k (2..4) is connected.
function D.local_window_on(k)
  for _, P in pairs(D.peers) do if P.on and P.ls == k then return true end end
  return false
end

-- Starts guest window k directly (no cmd window flashing).
function D.launch_guest(k)
  k = k or 2
  local dir = love.filesystem.getSourceBaseDirectory()
  local exe = dir .. '\\' .. (love.filesystem.getSource():match('([^/\\]+%.[eE][xX][eE])$') or 'BalatroCoop.exe')
  local params = '--disable-console --duo-guest --duo-slot ' .. k .. ' --duo-windows ' .. D.cfg.windows
    .. ' --duo-window ' .. D.place_of(k) .. ' --duo-layout ' .. D.cfg.layout
  if D.args.mod_dir then params = params .. ' --mod-dir "' .. D.args.mod_dir .. '"' end
  if D.args.bot then
    -- test runs: the second window plays as a bot too
    params = params .. ' --duo-bot --duo-seed GUESTSEED' .. (k > 2 and k or '')
    if D.args.speed then params = params .. ' --duo-speed ' .. D.args.speed end
    if D.args.quit_ante then params = params .. ' --duo-quit-ante ' .. D.args.quit_ante end
  end
  D.log('launch %s %s', exe, params)
  local ok, err = pcall(function()
    local ffi = require('ffi')
    pcall(ffi.cdef, [[void* ShellExecuteA(void* hwnd, const char* op, const char* file,
      const char* params, const char* dir, int show);]])
    ffi.load('shell32').ShellExecuteA(nil, 'open', exe, params, dir, 1)
  end)
  if not ok then
    D.log('ShellExecute failed (%s), using start', tostring(err))
    os.execute(string.format('start "" /D "%s" "%s" %s', dir, exe, params))
  end
end

------------------------------------------------------------ input
-- One PC, two windows: mouse+keyboard drive the focused window, gamepads
-- are split between windows. pad_first = which window gets gamepad #1
-- ('guest' = second window, 'host' = first window); the other window gets #2.
function D.allow_background_pads()
  if D.bg_pads then return end
  local ok, err = pcall(function()
    local ffi = require('ffi')
    pcall(ffi.cdef, 'int SDL_SetHint(const char *name, const char *value);')
    local sdl = ffi.load('SDL2')
    sdl.SDL_SetHint('SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS', '1')
    -- the click that focuses a window also counts as a click in the game
    sdl.SDL_SetHint('SDL_MOUSE_FOCUS_CLICKTHROUGH', '1')
  end)
  D.bg_pads = ok
  D.log('background pads %s %s', tostring(ok), tostring(err or ''))
end

local function pad_index(joystick)
  local n = 0
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then
      n = n + 1
      if j == joystick then return n end
    end
  end
end

function D.pad_allowed(joystick)
  if not D.role or not joystick or joystick == (G.CONTROLLER and G.CONTROLLER.keyboard_controller) then return true end
  if type(joystick) ~= 'userdata' then return true end
  local idx = pad_index(joystick)
  local want = D.my_pad()
  if not idx or not want then return true end
  return idx == want
end

-- Which gamepad drives this window when several windows share one PC: pad_first = 'guest'
-- -> window k gets gamepad k-1 and the host (mouse) the last one; 'host' -> the host gets
-- #1 and window k gets #k. A window alone on its PC (a player over the network, or a
-- host with no local windows) takes any gamepad.
function D.my_pad()
  local host_first = D.cfg.pad_first == 'host'
  if D.role == 'guest' then
    if not D.args.guest then return nil end
    local k = D.slot or 2
    return host_first and k or (k - 1)
  end
  local n = 1
  for _, P in pairs(D.peers) do if P.on and P.ls and P.ls > 0 then n = math.max(n, P.ls) end end
  if D.launched then for k in pairs(D.launched) do n = math.max(n, k) end end
  if n == 1 then return nil end
  return host_first and 1 or n
end

local function guard_pad(name)
  local orig = love[name]
  if not orig then return end
  love[name] = function(joystick, ...)
    if not D.pad_allowed(joystick) then return end
    return orig(joystick, ...)
  end
end
guard_pad('gamepadpressed')
guard_pad('gamepadreleased')
guard_pad('joystickaxis')

local function guard_mouse(name)
  local orig = love[name]
  if not orig then return end
  love[name] = function(...)
    if D.role and not love.window.hasFocus() then return end
    return orig(...)
  end
end
-- Only passing movement is ignored. A click on the other window works at once:
-- the game picks the clicked element from the last move, so move it there first.
local orig_mousemoved = love.mousemoved
guard_mouse('mousemoved')
local orig_mousepressed = love.mousepressed
love.mousepressed = function(x, y, ...)
  if D.role and orig_mousemoved then orig_mousemoved(x, y, 0, 0, false) end
  return orig_mousepressed(x, y, ...)
end
guard_mouse('wheelmoved')

------------------------------------------------------------ menu
local function menu_btn(id, label, colour)
  return {n = G.UIT.R, config = {align = 'cm', padding = 0.06}, nodes = {
    UIBox_button{button = id, label = {label}, minw = 6, minh = 0.8, colour = colour, scale = 0.45}}}
end
local function menu_text(t, scale, colour)
  return {n = G.UIT.R, config = {align = 'cm', padding = 0.05}, nodes = {
    {n = G.UIT.T, config = {text = t, scale = scale or 0.4, colour = colour or G.C.UI.TEXT_LIGHT, shadow = true}}}}
end

-- This PC's IPv4 addresses other players can reach it on (LAN, Radmin VPN, ZeroTier...).
function D.my_addresses()
  local list, seen = {}, {}
  local function add(ip)
    if ip and ip:match('^%d+%.%d+%.%d+%.%d+$') and not ip:match('^127%.') and not ip:match('^169%.254%.')
      and not seen[ip] then
      seen[ip] = true
      list[#list + 1] = ip
    end
  end
  pcall(function()
    local _, info = socket.dns.toip(socket.dns.gethostname())
    for _, ip in ipairs(info and info.ip or {}) do add(ip) end
  end)
  -- the address of the default route (sends nothing)
  pcall(function()
    local u = socket.udp()
    u:setpeername('192.0.2.1', 9)
    add((u:getsockname()))
    u:close()
  end)
  return list
end

-- "1 (you), 2, 3"
local function players_text()
  local parts = {{s = D.slot or 1, t = (D.slot or 1) .. ' (' .. L('you') .. ')'}}
  for _, P in ipairs(D.others()) do parts[#parts + 1] = {s = P.slot or 9, t = tostring(P.slot or '?')} end
  table.sort(parts, function(a, b) return a.s < b.s end)
  local out = {}
  for i, p in ipairs(parts) do out[i] = p.t end
  return string.format(L('players'), table.concat(out, ', '))
end

-- Host (or not in co-op yet): connection buttons + settings.
-- Guest: status, the host's settings as text, and "turn off".
G.FUNCS.duo_menu = function(e)
  G.SETTINGS.paused = true
  D.join_edit = nil
  local btn, text = menu_btn, menu_text
  local pad_text = D.cfg.pad_first == 'host' and L('pad_host') or L('pad_guest')
  local nodes = {text(L('title'), 0.6)}
  if D.role == 'guest' then
    nodes[#nodes + 1] = text(D.active and L('guest_ok') or L('guest_wait'))
    if D.active then nodes[#nodes + 1] = text(players_text()) end
    nodes[#nodes + 1] = text(L('guest_settings'), 0.45)
    if D.args.guest then
      nodes[#nodes + 1] = text(L('pad') .. ': ' .. pad_text)
      nodes[#nodes + 1] = text(L('side') .. ': ' .. (D.cfg.host_side == 'left' and L('side_left') or L('side_right')))
    end
    nodes[#nodes + 1] = btn('duo_shared_menu', L('rules_menu'), G.C.PURPLE)
    nodes[#nodes + 1] = btn('duo_share_menu', L('share_menu'), G.C.PURPLE)
    nodes[#nodes + 1] = btn('duo_off', L('disconnect'), G.C.RED)
  elseif D.role == 'host' then
    local n = D.player_count()
    nodes[#nodes + 1] = text(not D.active and L('host_wait') or (n > 2 and string.format(L('host_ok_n'), n)) or L('host_ok'))
    nodes[#nodes + 1] = text(players_text())
    nodes[#nodes + 1] = btn('duo_off', L('disconnect'), G.C.RED)
    nodes[#nodes + 1] = btn('duo_shared_menu', L('rules_menu'), G.C.PURPLE)
    nodes[#nodes + 1] = btn('duo_share_menu', L('share_menu'), G.C.PURPLE)
    nodes[#nodes + 1] = btn('duo_windows_menu', L('windows_menu'), G.C.GREY)
  else
    nodes[#nodes + 1] = btn('duo_two_windows', string.format(L('play_windows'), D.cfg.windows), G.C.BLUE)
    local wopts = {}
    for i = 2, D.MAX_PLAYERS do wopts[#wopts + 1] = tostring(i) end
    nodes[#nodes + 1] = create_option_cycle({label = L('windows'), scale = 0.8, w = 4, options = wopts,
      current_option = D.cfg.windows - 1, opt_callback = 'duo_set_windows'})
    nodes[#nodes + 1] = create_option_cycle({label = L('net'), scale = 0.8, w = 4,
      options = {L('net_off'), L('net_on')}, current_option = D.cfg.net == 'on' and 2 or 1,
      opt_callback = 'duo_set_net'})
    nodes[#nodes + 1] = btn('duo_host', L('host_only'), G.C.GREEN)
    nodes[#nodes + 1] = btn('duo_join_menu', L('join'), G.C.ORANGE)
    nodes[#nodes + 1] = btn('duo_shared_menu', L('rules_menu'), G.C.PURPLE)
    nodes[#nodes + 1] = btn('duo_share_menu', L('share_menu'), G.C.PURPLE)
    nodes[#nodes + 1] = btn('duo_windows_menu', L('windows_menu'), G.C.GREY)
  end
  G.FUNCS.overlay_menu{definition = create_UIBox_generic_options({contents = nodes})}
end

-- Submenu: where the windows go and which gamepad drives which window.
G.FUNCS.duo_windows_menu = function(e)
  D.join_edit = nil
  local nodes = {menu_text(L('windows_menu'), 0.5)}
  nodes[#nodes + 1] = create_option_cycle({label = L('pad'), scale = 0.8, w = 4,
    options = {L('pad_guest'), L('pad_host')}, current_option = D.cfg.pad_first == 'host' and 2 or 1,
    opt_callback = 'duo_set_pad'})
  nodes[#nodes + 1] = create_option_cycle({label = L('side'), scale = 0.8, w = 4,
    options = {L('side_right'), L('side_left')}, current_option = D.cfg.host_side == 'left' and 2 or 1,
    opt_callback = 'duo_set_side'})
  nodes[#nodes + 1] = create_option_cycle({label = L('layout'), scale = 0.8, w = 4,
    options = {L('layout_keep'), L('layout_halves')}, current_option = D.cfg.layout == 'halves' and 2 or 1,
    opt_callback = 'duo_set_layout'})
  G.FUNCS.overlay_menu{definition = create_UIBox_generic_options({contents = nodes, back_func = 'duo_menu'})}
end

-- Join by address. The game's own text field turns 0 into O (it is made for seeds), so
-- this one takes keys itself (love.textinput / keypressed below) while it is open.
G.FUNCS.duo_join_menu = function(e)
  D.join_edit = {text = D.cfg.address ~= '127.0.0.1' and D.cfg.address or ''}
  D.join_edit.shown = D.join_edit.text .. '_'
  local nodes = {menu_text(L('join_title'), 0.5), menu_text(L('join_hint'), 0.32)}
  nodes[#nodes + 1] = {n = G.UIT.R, config = {align = 'cm', padding = 0.1}, nodes = {
    {n = G.UIT.C, config = {align = 'cm', padding = 0.12, r = 0.1, minw = 5, minh = 0.8, colour = G.C.BLACK}, nodes = {
      {n = G.UIT.T, config = {ref_table = D.join_edit, ref_value = 'shown', scale = 0.5, colour = G.C.WHITE}}}}}}
  nodes[#nodes + 1] = menu_btn('duo_join_paste', L('paste'), G.C.GREY)
  nodes[#nodes + 1] = menu_btn('duo_join_go', L('join_go'), G.C.ORANGE)
  G.FUNCS.overlay_menu{definition = create_UIBox_generic_options({contents = nodes, back_func = 'duo_menu'})}
end
local function join_set(t)
  local je = D.join_edit
  if not je then return end
  je.text = (t or ''):gsub('[^%w%.%-:]', ''):sub(1, 40)
  je.shown = je.text .. '_'
end
D.join_set = join_set
G.FUNCS.duo_join_paste = function(e)
  local ok, t = pcall(love.system.getClipboardText)
  if ok and t then join_set(t:match('^%s*(%S+)') or '') end
end
G.FUNCS.duo_join_go = function(e)
  local je = D.join_edit
  if not je or je.text == '' then return end
  local addr = je.text
  D.join_edit = nil
  D.start_guest(addr)
  D.save_cfg()
  G.FUNCS.exit_overlay_menu()
end
local orig_textinput = love.textinput
love.textinput = function(t, ...)
  if D.join_edit then join_set(D.join_edit.text .. t); return end
  if orig_textinput then return orig_textinput(t, ...) end
end
local orig_keypressed = love.keypressed
love.keypressed = function(key, ...)
  local je = D.join_edit
  if je and G.OVERLAY_MENU then
    local ctrl = love.keyboard.isDown('lctrl') or love.keyboard.isDown('rctrl')
    if key == 'backspace' then join_set(je.text:sub(1, -2)); return
    elseif key == 'return' or key == 'kpenter' then G.FUNCS.duo_join_go(); return
    elseif key == 'v' and ctrl then G.FUNCS.duo_join_paste(); return
    elseif key ~= 'escape' and #key == 1 then return end
  elseif je and not G.OVERLAY_MENU then
    D.join_edit = nil
  end
  return orig_keypressed(key, ...)
end

-- Submenu: game rules, what is shared and what each player keeps.
-- Host edits them; the guest sees them as text.
local LEVELS = {'off', 'planets', 'all'}
local function sub_text(t, scale)
  return {n = G.UIT.R, config = {align = 'cm', padding = 0.05}, nodes = {
    {n = G.UIT.T, config = {text = t, scale = scale or 0.4, colour = G.C.UI.TEXT_LIGHT, shadow = true}}}}
end
-- Submenu "Game rules...": difficulty, target, deck, levels, tags, secret hands.
G.FUNCS.duo_shared_menu = function(e)
  local text = sub_text
  local level_names = {L('levels_off'), L('levels_planets'), L('levels_all')}
  local cur_level = 2
  for i, v in ipairs(LEVELS) do if v == D.cfg.levels then cur_level = i end end
  local nodes = {text(L('rules_title'), 0.5),text(DUO_T('Individual hand levels'),0.34),text(DUO_T('One tag from the host per player'),0.32)}
  if D.role == 'guest' then
    nodes[#nodes + 1] = text(L('guest_settings'), 0.45)
    nodes[#nodes + 1] = text(L('diff') .. ': x' .. tostring(D.cfg.diff))
    nodes[#nodes + 1] = text(L('per_player') .. ': ' .. (D.cfg.per_player == 'on' and L('net_on') or L('net_off')))
    nodes[#nodes + 1] = text(L('deck_mode') .. ': ' .. (D.shared_deck() and L('deck_shared') or L('deck_own')))
    nodes[#nodes + 1] = text(DUO_T('Individual secret hands'),0.34)
  else
    local cur = 1
    for i, v in ipairs(D.DIFFS) do if v == D.cfg.diff then cur = i end end
    local opts = {}
    for i, v in ipairs(D.DIFFS) do opts[i] = 'x' .. tostring(v) end
    nodes[#nodes + 1] = create_option_cycle({label = L('diff'), scale = 0.8, w = 4, options = opts,
      current_option = cur, opt_callback = 'duo_set_diff'})
    nodes[#nodes + 1] = create_option_cycle({label = L('per_player'), scale = 0.8, w = 4,
      options = {L('net_off'), L('net_on')}, current_option = D.cfg.per_player == 'on' and 2 or 1,
      opt_callback = 'duo_set_per_player'})
    nodes[#nodes + 1] = create_option_cycle({label = L('deck_mode'), scale = 0.8, w = 4,
      options = {L('deck_shared'), L('deck_own')}, current_option = D.shared_deck() and 1 or 2,
      opt_callback = 'duo_set_deck'})
    nodes[#nodes + 1] = text(DUO_T('Individual secret hands'),0.34)
  end
  G.FUNCS.overlay_menu{definition = create_UIBox_generic_options({contents = nodes, back_func = 'duo_menu'})}
end
-- Submenu "Sharing and viewing...": giving jokers, viewing the others' tables (later
-- money, cards, consumables).
G.FUNCS.duo_auto10=function(a) D.cfg.auto10=a.to_key==2 and 'on' or 'off';D.save_cfg() end
G.FUNCS.duo_share_menu = function(e)
  local text = sub_text
  local nodes = {text(L('share_title'), 0.5), text(DUO_T('No trading / One hand per player'),0.34)}
  if D.role == 'guest' then
    nodes[#nodes + 1] = text(L('guest_settings'), 0.45)
    nodes[#nodes+1]=text(D.cfg.view=='off' and DUO_T('Spectating off') or DUO_T('Spectating on'))
    nodes[#nodes+1]=text(D.cfg.bank=='on' and DUO_T('Shared money') or DUO_T('Individual money'))
  else
    nodes[#nodes + 1] = create_option_cycle({label = L('view'), scale = 0.8, w = 5,
      options = {L('view_on'), L('give_off')}, current_option = D.cfg.view == 'off' and 2 or 1,
      opt_callback = 'duo_set_view'})
    nodes[#nodes + 1] = create_option_cycle({label = L('bank'), scale = 0.8, w = 5,
      options = {L('net_off'), L('net_on')}, current_option = D.cfg.bank == 'on' and 2 or 1,
      opt_callback = 'duo_set_bank'})
  end
  nodes[#nodes+1]=create_option_cycle({label=DUO_T('When you run out of hands'),scale=.72,w=5,options={DUO_T('Stay at my table'),DUO_T('Watch partner')},current_option=D.cfg.auto10=='on' and 2 or 1,opt_callback='duo_auto10'})
  nodes[#nodes + 1] = text(DUO_T('Tab   View table      Right click   Ping card'),0.32)
  G.FUNCS.overlay_menu{definition = create_UIBox_generic_options({contents = nodes, back_func = 'duo_menu'})}
end
D.BUYS = {'off', 'room', 'always'}
D.BUY_NAMES = {off = 'give_off', room = 'buy_room', always = 'give_always'}
G.FUNCS.duo_set_give_cons = function(args)
  D.noTrades()
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_give_cards = function(args)
  D.noTrades()
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_buy_for = function(args)
  D.noTrades()
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_bank = function(args)
  D.cfg.bank = args.to_key == 2 and 'on' or 'off'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_view = function(args)
  D.cfg.view = args.to_key == 2 and 'off' or 'on'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_windows = function(args)
  D.cfg.windows = (args.to_key or 1) + 1
  D.save_cfg()
  -- the button text says how many windows
  G.E_MANAGER:add_event(Event({blocking = false, func = function() G.FUNCS.duo_menu(); return true end}))
end
G.FUNCS.duo_set_net = function(args)
  D.cfg.net = args.to_key == 2 and 'on' or 'off'
  D.save_cfg()
end
G.FUNCS.duo_set_per_player = function(args)
  D.cfg.per_player = args.to_key == 2 and 'on' or 'off'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_give = function(args)
  D.noTrades()
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_levels = function(args)
  D.cfg.levels='off'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_tags = function(args)
  D.cfg.tags='own'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_hands = function(args)
  D.cfg.hands = 'own'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_layout = function(args)
  D.cfg.layout = args.to_key == 2 and 'halves' or 'keep'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_diff = function(args)
  D.cfg.diff = D.DIFFS[args.to_key] or 1
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_deck = function(args)
  D.cfg.deck_mode = args.to_key == 2 and 'own' or 'shared'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_pad = function(args)
  D.cfg.pad_first = args.to_key == 2 and 'host' or 'guest'
  D.save_cfg(); D.send_cfg()
end
G.FUNCS.duo_set_side = function(args)
  D.cfg.host_side = args.to_key == 2 and 'left' or 'right'
  D.save_cfg(); D.send_cfg()
  if D.arranged then D.arrange(D.my_place()) end
end
G.FUNCS.duo_two_windows_go = function()
  D.start_host()
  D.place(D.place_of(1))
  -- a guest still running from before reconnects within a second; open a new one only if not
  D.launch_at = love.timer.getTime() + 2.5
end
G.FUNCS.duo_two_windows = function(e)
  G.FUNCS.duo_two_windows_go()
  G.FUNCS.exit_overlay_menu()
end
G.FUNCS.duo_host = function(e)
  -- a host with no windows of its own is for network players: listen on the network
  if D.cfg.net ~= 'on' then D.cfg.net = 'on'; D.save_cfg() end
  D.start_host()
  G.FUNCS.exit_overlay_menu()
end
G.FUNCS.duo_join = function(e) D.start_guest(); G.FUNCS.exit_overlay_menu() end
G.FUNCS.duo_off = function(e) D.stop(); G.FUNCS.exit_overlay_menu() end

------------------------------------------------------------ overlay
local function status_lines()
  local lines = {}
  local now = love.timer.getTime()
  local board
  if not D.coop() then
    if D.role=='host' then lines[1]=L(D.active and 'host_ok' or 'host_wait')
    elseif D.role=='guest' then lines[1]=L(D.active and 'guest_ok' or 'guest_wait') end
    D.topScore=nil
  else
    local ph=phase()
    if (G.GAME.facing_blind and ph=='round') or ph=='eval' then
      local r=D.R(G.GAME.round)
      local parts={{slot=D.slot or 1,name=D.v11 and D.v11.name() or DUO_T('You'),value=r.mine}}
      for _,p in ipairs(D.others(true)) do
        local x=r.p[p.uid]
        parts[#parts+1]={uid=p.uid,slot=p.slot or 2,name=D.v11 and D.v11.name(p) or D.two_players() and DUO_T('Partner') or (DUO_T('P')..tostring(p.slot)),value=x and (x.theirs+x.pending) or 0}
      end
      board={r=r,eval=ph=='eval',parts=parts,round=G.GAME.round,total=r.endTotal or G.GAME.chips,target=r.endGoal or G.GAME.blind.chips}
      D.topScore=board
    elseif ph=='eval' and D.topScore and D.topScore.round==G.GAME.round then
      board=D.topScore
    else D.topScore=nil end
    if D.wait_text and D.wait_text~='first_hand_pending' and not (D.view and board and board.r.my_status=='out') and not (board and board.total>=board.target and not D.duoReady(board.r)) then lines[#lines + 1] = D.wait_text end
    if D.wishes and (G.STATE == G.STATES.BLIND_SELECT or ph == 'shop') then
      -- every other player's wish for this blind screen (shown in the shop too: the host
      -- comes back from the shop to a blind the others already voted on)
      for _, P in ipairs(D.others()) do
        local w = D.wishes[P.uid]
        if w and D.wish_valid(w) then
          local key = G.GAME.round_resets.blind_choices[w.d]
          local ok, name = pcall(localize, {type = 'name_text', set = 'Blind', key = key})
          name = ok and name or tostring(w.d)
          if not D.two_players() then
            lines[#lines + 1] = string.format(L(w.a == 'sel' and 'wish_sel_n' or 'wish_skip_n'), D.peer_name(P), name)
          else
            lines[#lines + 1] = string.format(L(w.a == 'sel' and 'wish_sel' or 'wish_skip'), name)
          end
        end
      end
    end
    if G.STATE == G.STATES.BLIND_SELECT then
      if D.role == 'guest' then
        -- the host may be waiting for someone the guest can't see: say who
        lines[#lines + 1] = D.blind_wait and L('boss_wait') or D.others_not_ready() or L('wait_host')
      elseif not D.peer_ready() then
        lines[#lines + 1] = D.not_ready_text()
      end
    end
    if D.peer_over() then lines[#lines + 1] = L('peer_over') end
  end
  for i = #D.toasts, 1, -1 do
    if D.toasts[i].t < now then table.remove(D.toasts, i) end
  end
  for _, t in ipairs(D.toasts) do lines[#lines + 1] = t.text end
  if D.active then for _,p in ipairs(D.others()) do if p.version and p.version~=D.VERSION then lines[#lines+1]=DUO_T('Different versions · Both of you, update the mod');break end end end
  return lines,board
end

function D.viewerCount()
  if not D.coop() or D.cfg.view=='off' then return 0 end
  local now,n=love.timer.getTime(),0
  for uid,w in pairs(D.watchers) do
    local p=D.peers[uid]
    if p and p.on and w.t and now-w.t<=7 then n=n+1 end
  end
  return n
end
function D.menuEdge(sw,sh)
  local t=G.HUD and G.HUD.T
  local scale=G.TILESIZE and G.TILESCALE and G.TILESIZE*G.TILESCALE
  local cx=G.HUD and G.HUD.container and G.HUD.container.T and G.HUD.container.T.x or 0
  local edge=t and scale and t.x and t.w and (t.x+cx+t.w)*scale
  if not edge or edge<sw*0.21 or edge>sw*0.43 then
    edge=sw*0.5-5.45*math.min(sw/22,sh/12.9)
  end
  return math.floor(edge+0.5)
end
function D.draw()
  if not D.role and #D.toasts==0 then return end
  local lines,board=status_lines()
  local font=G.LANG and G.LANG.font and G.LANG.font.FONT
  local viewers=D.viewerCount()
  local effects=D.view and D.view.fxLabels and #D.view.fxLabels>0 and not D.view.deck and not G.OVERLAY_MENU
  local watched=not G.OVERLAY_MENU and D.view and D.view.P and D.view.P.slot
  if D.coop() and G.OVERLAY_MENU then board=nil;lines={} end
  if not font or (not (D.v11 and D.v11.final) and not board and #lines==0 and viewers==0 and not watched and not effects and not (D.coop() and not G.OVERLAY_MENU)) then return end
  local lg=love.graphics
  lg.push('all')
  local ok,err=pcall(function()
    lg.origin();lg.setCanvas();lg.setShader();lg.setFont(font)
    if effects then D.drawEffects(D.view,lg,font) end
    local sw,sh=lg.getDimensions()
    local h=math.floor(math.max(19,math.min(sh*0.042,sw*0.042,54)))
    local pad=math.max(2,math.floor(h*0.07))
    local function box(x,y,w,ht,c)
      lg.setColor(c)
      lg.rectangle('fill',math.floor(x),math.floor(y),math.ceil(w),math.ceil(ht),pad*1.5,pad*1.5)
    end
    local function label(t,x,y,w,ht,c)
      local scale=math.min(ht/font:getHeight(),w/math.max(1,font:getWidth(t)))
      local px=math.floor(x+(w-font:getWidth(t)*scale)/2)
      local py=math.floor(y+(ht-font:getHeight()*scale)/2)
      lg.setColor(0.05,0.09,0.13,0.68);lg.print(t,px,py+1,0,scale,scale)
      lg.setColor(c);lg.print(t,px,py,0,scale,scale)
    end
    local slate={0.16,0.24,0.28,1}
    local edge={0.43,0.55,0.58,1}
    local y=0
    local startX=D.menuEdge(sw,sh)
    if viewers>0 and not G.OVERLAY_MENU and not G.screenwipe then
      local v=D.view
      local button=v and v.boxes and v.boxes.returnHome or D.watchBox
      local deck=v and v.areas and v.areas.deck or G.deck
      local unit=(G.TILESIZE or 0)*(G.TILESCALE or 0)
      local anchor=(button and not button.REMOVED and button) or deck
      local t=anchor and (anchor.VT or anchor.T)
      if t and t.x and t.y and t.w and t.h and unit>0 and not anchor.REMOVED then
        local u=math.floor(math.max(17,math.min(40,unit*0.39)))
        local r=math.floor(u*0.54)
        local x=math.floor((t.x+t.w)*unit+r+u*.28)
        local cy=math.floor((t.y+t.h*.5)*unit)
        if x+r>sw-4 or anchor==deck then
          x=math.min(sw-r-6,math.floor((t.x+t.w*0.84)*unit))
          cy=math.floor(t.y*unit-r-math.max(3,math.floor(u*0.22)))
        end
        if x>r and cy>r and cy+r<sh then
          local ink={0.23,0.13,0.33,1}
          local function disc(dx,dy,size,col)
            lg.setColor(col)
            lg.circle('fill',x+dx,cy+dy,size)
          end
          disc(0,math.max(1,u*.065),r,{0.06,0.045,0.10,0.7})
          disc(0,0,r,{0.72,0.52,0.88,1})
          disc(0,0,r-math.max(1,math.floor(u*.05)),ink)
          lg.setColor(G.C.WHITE)
          lg.polygon('fill',x-u*.39,cy,x-u*.23,cy-u*.16,x,cy-u*.215,x+u*.23,cy-u*.16,x+u*.39,cy,x+u*.23,cy+u*.16,x,cy+u*.215,x-u*.23,cy+u*.16)
          disc(0,0,u*.173,ink)
          disc(0,0,u*.105,G.C.GOLD)
          disc(-u*.045,-u*.045,u*.032,G.C.WHITE)
          local mx,my=love.mouse.getPosition()
          if (mx-x)^2+(my-cy)^2<=(r+2)^2 then
            local tip=viewers==1 and DUO_T('Watching you') or (viewers..DUO_T(' spectators'))
            local ht=math.floor(u*1.05)
            local tw=math.min(sw*.45,font:getWidth(tip)*ht*.78/font:getHeight()+u*.7)
            local tx=math.max(3,math.min(sw-tw-5,x+r-tw))
            local ty=cy-r-ht-u*.28
            if ty<0 then ty=cy+r+u*.28 end
            box(tx,ty,tw,ht,ink)
            label(tip,tx+u*.25,ty+ht*.08,tw-u*.5,ht*.82,G.C.WHITE)
          end
        end
      end
    end
    local now=love.timer.getTime()
    local peer=not G.OVERLAY_MENU and D.coop() and D.others()[1]
    local still=G.SETTINGS and G.SETTINGS.reduced_motion
    if peer then
      local msg=(D.v11 and D.v11.name(peer) or DUO_T('P')..peer.slot)..'  '..D.partnerStatus(peer)
      local bg=D.PLAYER_COLOURS[peer.slot] or G.C.PURPLE
      if peer.version and peer.version~=D.VERSION then
        msg=(D.v11 and D.v11.name(peer) or DUO_T('P')..peer.slot)..DUO_T(' different version')
        bg=G.C.RED
      end
      local hscale=(G.TILESIZE or 0)*(G.TILESCALE or 0)
      local hcx=G.HUD and G.HUD.container and G.HUD.container.T and G.HUD.container.T.x or 0
      local hudX=G.HUD and G.HUD.T and hscale>0 and math.floor((G.HUD.T.x+hcx)*hscale+0.5)
      local hudW=G.HUD and G.HUD.T and hscale>0 and math.floor(G.HUD.T.w*hscale+0.5)
      local inset=math.max(6,math.floor(h*0.24))
      local px=(hudX and hudW and hudW>h*3) and (hudX+inset) or math.max(8,math.floor(startX*0.14))
      local width=(hudX and hudW and hudW>h*3) and (hudW-inset*2) or math.max(h*3,startX-px-inset)
      local py=math.max(2,pad)
      local ph=h-pad
      local ready11=(peer.phase=='shop' or peer.phase=='blind') and peer.live and tonumber(peer.live.ready)==1
      box(px,py+2,width,ph,{0.04,0.065,0.085,0.90})
      box(px-1,py-1,width+2,ph+2,ready11 and G.C.GOLD or {0.26,0.35,0.39,0.95})
      box(px,py,width,ph,{0.11,0.16,0.20,0.98})
      local barW=math.max(5,math.floor(h*0.15))
      box(px+pad*1.5,py+pad*1.4,barW,ph-pad*2.8,ready11 and G.C.GOLD or bg)
      label(msg,px+barW+pad*3.2,py+pad*0.8,width-barW-pad*4.8,ph-pad*1.6,ready11 and G.C.GOLD or G.C.WHITE)
    end
    if board then
      local n=#board.parts
      local w=math.floor(math.min(sw-startX-3*pad,h*(12+6.8*n)))
      local x=startX
      local r=board.r
      r.tween=r.tween or {}
      local function score(k,value)
        local a=r.tween[k]
        if not a or still then a={start=value,goal=value,time=now-1};r.tween[k]=a end
        if a.goal~=value then a.start,a.goal,a.time=a.current or a.goal,value,now end
        local f=math.max(0,math.min(1,(now-a.time)/.38))
        a.current=f==1 and value or math.floor(a.start+(value-a.start)*(1-(1-f)^3)+.5)
        return a.current,math.sin(f*math.pi)
      end
      local total
      local sum=0
      for i,p in ipairs(board.parts) do
        p.display,p.bump=score(p.slot,p.value)
        sum=sum+math.max(0,p.display)
      end
      total=sum
      if board.eval and sum==0 then total=board.total end
      local win=r.wonAt and now-r.wonAt
      local pulse=win and win<1.4 and not still and math.sin(win*math.pi/1.4) or 0
      local mid=w*(n<=2 and .42 or .33)
      local side=(w-mid)/n
      local left=math.ceil(n/2)
      local bh=board.eval and h*1.82 or h
      box(x,math.max(2,pad)+2,w,bh-pad+2,{0.04,0.07,0.09,0.88})
      box(x-1,math.max(2,pad)-1,w+2,bh-pad+2,{0.28,0.37,0.41,0.96})
      box(x,math.max(2,pad),w,bh-pad,{0.11,0.16,0.20,0.98})
      for i,p in ipairs(board.parts) do
        local xx=x+(i-1)*side+(i>left and mid or 0)
        local col=D.PLAYER_COLOURS[p.slot] or G.C.PURPLE
        local watching=watched==p.slot
        local py=math.max(2,pad)+pad
        local ph=h-pad*3
        box(xx+2*pad,py+1,side-4*pad,ph,{0.04,0.07,0.09,0.85})
        box(xx+2*pad,py,side-4*pad,ph,watching and {0.95,0.75,0.25,0.92} or darken(col,.32))
        box(xx+2*pad+(watching and pad or 0),py+(watching and pad or 0),side-(watching and 6 or 4)*pad,ph-(watching and 2*pad or pad),watching and {0.10,0.14,0.18,1} or col)
        local title=watching and (DUO_T('Watching ')..p.name..'   ') or (p.name..'  ')
        local bump=p.bump*pad
        local stat=p.uid and r.p[p.uid]
        local needsHand=not board.eval and board.total>=board.target and not r.reported and not r.ended and
          ((i==1 and not D.playedHere() and G.STATE~=G.STATES.HAND_PLAYED) or
           (i>1 and not (stat and (stat.played or stat.status or stat.playing))))
        local reserve=needsHand and h*.81 or (D.v11 and D.v11.part(p,xx,side,h,pad,label,box,lg,board.eval,needsHand,sw) or 0)
        local scoreTxt=number_format(p.display)
        local innerX=xx+3*pad
        local innerW=side-6*pad-reserve
        local swScore=math.min(innerW*0.44,math.max(h*1.05,font:getWidth(scoreTxt)*(ph*0.72)/font:getHeight()+pad*3.5))
        local sx=innerX+innerW-swScore
        local nameW=innerW-swScore-pad*1.5
        local nameTxt=(title:gsub('%s+$',''))
        box(sx,py+pad,swScore,ph-2*pad,{0.06,0.095,0.13,0.90})
        label(scoreTxt,sx+pad,py+pad-bump,swScore-2*pad,ph-2*pad+bump,watching and G.C.GOLD or G.C.WHITE)
        label(nameTxt,innerX,py+pad-bump,math.max(h,nameW),ph-2*pad+bump,watching and G.C.GOLD or G.C.WHITE)
        if needsHand then
          local x0=math.floor(xx+side-reserve-3*pad)
          local y0=math.floor(h*.16)
          local u=math.max(1,math.floor(h/20))
          local cw,ch=math.floor(h*.43),math.floor(h*.59)
          local ink={.14,.10,.19,1}
          local function card(x,y,c)
            lg.setColor(ink);lg.rectangle('fill',x-u,y-u,cw+2*u,ch+2*u,2*u,2*u)
            lg.setColor(c);lg.rectangle('fill',x,y,cw,ch,u,u)
          end
          card(x0,y0+2*u,G.C.WHITE)
          local front=x0+math.floor(h*.18)
          card(front,y0,G.C.GOLD)
          lg.setColor(ink)
          local cx=math.floor(front+cw/2-u)
          lg.rectangle('fill',cx,y0+2*u,2*u,math.max(2,ch-7*u))
          lg.rectangle('fill',cx,y0+ch-4*u,2*u,2*u)
          if love.mouse then
            local mx,my=love.mouse.getPosition()
            if mx>=x0-pad and mx<=xx+side-pad and my>=0 and my<h then
              local tip=i==1 and DUO_T('Play a hand') or (DUO_T('Waiting for ')..p.name)
              local tw=math.min(side,h*5)
              local tx=xx+side-tw-pad
              box(tx,h+pad,tw,h*.74,slate)
              label(tip,tx+pad,h+2*pad,tw-2*pad,h*.74-2*pad,G.C.GOLD)
            end
          end
        end
        if board.eval then
          local stat=i==1 and r or r.p[p.uid]
          local count=stat and stat.n
          local best=stat and stat.best
          local info=(count or '-')..(count==1 and DUO_T(' hand') or DUO_T(' hands'))..DUO_T('   Best ')..(best and number_format(best) or '-')
          label(info,xx+2*pad,h,side-4*pad,h*.62,G.C.WHITE)
        end
      end
      local goal=number_format(total)..' / '..number_format(board.target)
      local mx=x+left*side+2*pad
      local mw=mid-4*pad
      local ht=pad*(1.6+pulse*.6)
      if win and win<1.15 and not board.eval then goal=DUO_T('Blind defeated!') end
      label(goal,mx,pad*(1-pulse),mw,h-ht-2*pad+pulse*pad,board.total>=board.target and G.C.GREEN or G.C.GOLD)
      local barY=h-ht-pad
      box(mx,barY,mw,ht,{.06,.09,.12,1})
      local pos=0
      for _,p in ipairs(board.parts) do
        local width=math.min(mw-pos,mw*math.max(0,p.display)/math.max(1,sum,board.target))
        if width>=1 then
          lg.setColor(board.total>=board.target and D.duoReady(r) and G.C.GOLD or D.PLAYER_COLOURS[p.slot] or G.C.PURPLE)
          lg.rectangle('fill',mx+pos,barY,width,ht)
        end
        pos=pos+width
      end
      if board.eval then label(board.total>=board.target and DUO_T('Blind defeated!') or DUO_T('Round over'),mx,h-pad*pulse,mw,h*.62+pad*2*pulse,G.C.GOLD) end
      y=bh+pad
    elseif watched then
      local w=math.min(sw-startX-2*pad,5.6*h)
      local py=math.max(2,pad)
      local ph=h-pad
      box(startX,py+2,w,ph,{0.04,0.07,0.09,0.88})
      box(startX-1,py-1,w+2,ph+2,{0.95,0.75,0.25,0.88})
      box(startX,py,w,ph,{0.11,0.16,0.20,0.97})
      local wp=D.view and D.view.P;label(DUO_T('Watching ')..(D.v11 and wp and D.v11.name(wp) or DUO_T('P')..watched),startX+pad*2,py+pad*0.5,w-pad*4,ph-pad,G.C.GOLD)
    end

    if #lines>0 then
      local t=lines[#lines]
      local accent=peer and D.PLAYER_COLOURS[peer.slot] or G.C.GOLD
      local badge=nil
      local body=t
      local who,act,rest=t:match('^(.-) quiere:%s*(%S+)%s*(.*)$')
      if not who then who,act,rest=t:match('^(.-) wants to:%s*(%S+)%s*(.*)$') end
      if act=='SKIP' then act='OMITIR' elseif act=='SELECT' or act==DUO_T('SELECT') then act='SELECCIONAR' end
      if who and act then
        badge=act=='OMITIR' and DUO_T('SKIP') or (act=='SELECCIONAR' and DUO_T('SELECT') or act)
        accent=act=='OMITIR' and G.C.ORANGE or (act=='SELECCIONAR' and G.C.BLUE or accent)
        local pname=(D.v11 and peer and D.v11.name(peer)) or DUO_T('Partner')
        body=pname..(rest~='' and ('  →  '..rest) or '')
      end
      local ht=math.max(26,math.floor(h*0.86))
      local scale=ht*0.64/font:getHeight()
      local bw=badge and math.floor(font:getWidth(badge)*ht*0.52/font:getHeight()+pad*4.5) or 0
      local tw=math.floor(font:getWidth(body)*scale)
      local w=math.min(sw-((board or watched or peer) and startX or 0)-6*pad,bw+tw+(badge and 7 or 6)*pad)
      local left=(board or watched or peer) and startX or 0
      local x=math.floor(left+(sw-left-w)/2)
      local by=y==0 and math.max(pad*2,math.floor(h*0.20)) or (y+pad)
      local r=math.max(6,math.floor(ht*0.24))
      -- Soft shadow + chunky Balatro bottom emboss
      lg.setColor(0,0,0,0.42);lg.rectangle('fill',x+2,by+4,w,ht,r,r)
      lg.setColor(0.04,0.065,0.085,0.98);lg.rectangle('fill',x,by+3,w,ht,r,r)
      -- Outer accent border
      lg.setColor(accent[1],accent[2],accent[3],0.95);lg.rectangle('fill',x-2,by-2,w+4,ht+4,r+1,r+1)
      -- Dark slate body
      lg.setColor(0.11,0.16,0.20,0.98);lg.rectangle('fill',x,by,w,ht,r,r)
      if badge then
        -- Action pill badge on the left
        local bpx,bpy,bpw,bph=x+pad*1.2,by+pad*1.2,bw,ht-pad*2.4
        lg.setColor(accent[1]*0.65,accent[2]*0.65,accent[3]*0.65,1);lg.rectangle('fill',bpx,bpy+2,bpw,bph,math.max(4,r-2),math.max(4,r-2))
        lg.setColor(accent[1],accent[2],accent[3],1);lg.rectangle('fill',bpx,bpy,bpw,bph,math.max(4,r-2),math.max(4,r-2))
        label(badge,bpx+pad*0.8,bpy+1,bpw-pad*1.6,bph-2,G.C.WHITE)
        label(body,bpx+bpw+pad*2,by+pad*0.9,w-bw-pad*5,ht-pad*1.8,{1,0.96,0.88,1})
      else
        -- Clean left accent stripe
        lg.setColor(accent[1],accent[2],accent[3],1);lg.rectangle('fill',x+pad*1.2,by+pad*1.6,math.max(3,pad),ht-pad*3.2,2,2)
        label(body,x+pad*3.5,by+pad*0.9,w-pad*5,ht-pad*1.8,G.C.WHITE)
      end
    end
    if D.v11 then D.v11.extra(lg,box,label,sw,sh,h,pad,startX) end
  end)
  lg.pop()
  if not ok and not D.topErr then D.topErr=true; D.log('ERR top score %s',tostring(err)) end
end

------------------------------------------------------------ bot (tests)
-- --duo-bot plays by itself: simple hands, leaves shops, host picks blinds.
D.botst = {next = 0}
local function bot_pick()
  local cards = {}
  for _, c in ipairs(G.hand.cards) do cards[#cards + 1] = c end
  local by = {}
  for _, c in ipairs(cards) do
    local id = c:get_id(); by[id] = by[id] or {}; table.insert(by[id], c)
  end
  local best
  for id, g in pairs(by) do
    if not best or #g > #best or (#g == #best and id > best.id) then best = g; best.id = id end
  end
  if best and #best >= 2 then
    local out = {}
    for i = 1, math.min(4, #best) do out[i] = best[i] end
    return out, false
  end
  table.sort(cards, function(a, b) return a:get_id() > b:get_id() end)
  local out = {}
  for i = 1, math.min(5, #cards) do out[i] = cards[i] end
  return out, true
end

function D.bot_update(dt)
  local st = D.botst
  local now = love.timer.getTime()
  if now < st.next then return end
  st.next = now + 0.4
  if not G.STAGE then return end
  if D.args.speed then G.SETTINGS.GAMESPEED = D.args.speed end
  -- test: the host looks at the others' screens in its first shop (Tab), shows P2's deck,
  -- then Tab on to the next player and back to its own table
  if D.args.test_view and D.role == 'host' and not st.view_done and in_run() and G.STATE == G.STATES.SHOP
    and G.GAME.round >= 1 and #D.others() > 0 then
    local vs = st.view
    if not vs then
      st.view = {t = now, stage = 1}
      love.keypressed('tab')
      D.log('BOT view open %s', tostring(D.view and D.view.P.slot))
      st.next = now + 0.5
      return
    end
    local dtv = now - vs.t
    if vs.stage == 1 and dtv > 6 then
      vs.stage = 2
      D.log('BOT view deck')
      G.FUNCS.duo_view_deck()
    elseif vs.stage == 2 and dtv > 12 then
      vs.stage = 3
      love.keypressed('tab')
      D.log('BOT view next %s', tostring(D.view and D.view.P.slot))
    elseif vs.stage == 3 and dtv > 17 then
      -- Tab until the own table is back
      for _ = 1, 4 do if D.view then love.keypressed('tab') end end
      st.view_done = true
      D.log('BOT view done open=%s overlay=%s', tostring(D.view ~= nil), tostring(G.OVERLAY_MENU ~= nil))
    end
    st.next = now + 0.5
    return
  end
  -- test: window 2 looks at the host's table in the middle of round 2 (cards in hand)
  if D.args.test_view and D.role == 'guest' and D.slot == 2 and not st.view2_done and in_run()
    and G.STATE == G.STATES.SELECTING_HAND and G.GAME.round >= 2 then
    if not st.view2 then
      st.view2 = now
      love.keypressed('tab')
      D.log('BOT view2 open %s', tostring(D.view and D.view.P.slot))
    elseif now - st.view2 > 7 then
      for _ = 1, 4 do if D.view then love.keypressed('tab') end end
      st.view2_done = true
      D.log('BOT view2 done open=%s', tostring(D.view ~= nil))
    end
    st.next = now + 0.5
    return
  end
  -- test (-View -TestTags -PackLag): window 2 skips its own Arcana pack from the Charm
  -- Tag at once and, from the blind screen, looks at the host still in its pack (the copy
  -- of an open Tarot pack seen from another state)
  local host_p = D.args.test_view and D.args.test_tags and D.host_peer and D.host_peer()
  if D.args.test_view and D.args.test_tags and D.role == 'guest' and D.slot == 2 and not st.viewp_done and in_run()
    and G.STATE == G.STATES.BLIND_SELECT and G.GAME.round_resets.ante == 1 and (st.viewp or (host_p and host_p.phase == 'shop')) then
    if not st.viewp then
      st.viewp = now
      love.keypressed('tab')
      D.log('BOT viewpack open %s', tostring(D.view and D.view.P.slot))
    elseif now - st.viewp > 3 and not st.viewp_shot then
      st.viewp_shot = true
      local a = D.view and D.view.areas
      local function y(ar) return ar and ar.T and string.format('%.2f', ar.T.y) or '-' end
      D.log('BOT viewpack shot pack=%s hand=%s packst=%s', y(a and a.pack), y(a and a.hand), tostring(D.view and D.view.snap and D.view.snap.packst))
    elseif now - st.viewp > 9 then
      for _ = 1, 4 do if D.view then love.keypressed('tab') end end
      st.viewp_done = true
      D.log('BOT viewpack done open=%s', tostring(D.view ~= nil))
    end
    st.next = now + 0.5
    return
  end
  -- test: play the whole run in gamepad mode (as the guest over Parsec does)
  if D.args.test_pad and G.CONTROLLER then
    -- the game's own emulated pad (no real one in the test VM)
    G.CONTROLLER:set_gamepad(G.CONTROLLER.keyboard_controller)
    G.CONTROLLER:set_HID_flags('button')
    -- and wander with the D-pad between actions: focus moves show card tooltips
    if not st.pad and in_run() and not G.CONTROLLER.held_buttons.a then
      local dirs = {'dpleft', 'dpright', 'dpup', 'dpdown'}
      local d = dirs[math.random(1, 4)]
      love.gamepadpressed(G.CONTROLLER.keyboard_controller, d)
      love.gamepadreleased(G.CONTROLLER.keyboard_controller, d)
      st.wander = (st.wander or 0) + 1
    end
  end
  G.SETTINGS.tutorial_complete = true
  if now - (st.dbg or 0) > 5 then
    st.dbg = now
    D.log('BOT stage=%s st=%s q=%d complete=%s wipe=%s paused=%s bs=%s overlay=%s resumed=%s', tostring(G.STAGE),
      tostring(G.STATE), #G.E_MANAGER.queues.base, tostring(G.STATE_COMPLETE), tostring(G.screenwipe ~= nil),
      tostring(G.SETTINGS.paused), tostring(G.blind_select ~= nil), tostring(G.OVERLAY_MENU ~= nil),
      tostring(D.resumed_at))
  end

  if G.STAGE == G.STAGES.MAIN_MENU then
    local follows = D.role == 'guest' and D.shared_deck()
    -- the partner is already in a run: the mod continues ours (host) or follows it (guest)
    local HS = D.role == 'guest' and D.host_sync() or nil
    if D.role == 'host' then for _, x in ipairs(D.others()) do if x.sync and x.sync.inrun then HS = x.sync end end end
    local partner_in_run = HS and HS.inrun and not (D.role == 'guest' and not D.shared_deck())
    if not st.started and not follows and not partner_in_run and (D.active or not D.role) and not G.screenwipe and G.MAIN_MENU_UI
      and now > (st.menu_t or now + 3) then
      st.started = true
      if D.args.test_continue then
        D.log('BOT continue')
        G.FUNCS.start_run(nil, {savetext = D.saved_game()})
      else
        D.log('BOT start')
        D.forced_back = D.args.bot_deck
        G.FUNCS.start_run(nil, {stake = D.args.bot_stake or 1, seed = D.args.seed or ('DUO' .. (D.role or 'SOLO'))})
      end
    end
    st.menu_t = st.menu_t or now + 3
    return
  end
  local s, S = G.STATE, G.STATES
  if in_run() and s == S.GAME_OVER then
    if not st.over then st.over = now; D.log('BOT gameover ante=%d round=%d', G.GAME.round_resets.ante, G.GAME.round) end
    if now - st.over > 4 then love.event.quit() end
    return
  end
  -- test: in its first shop the guest opens the run setup menu (Options -> New Run; the
  -- main menu Play button opens the same one): allowed. Play in it is refused and the
  -- menu stays open; then the bot closes it.
  if D.args.test_wish and D.role == 'guest' and in_run() and s == S.SHOP and G.shop and not G.screenwipe then
    if not st.gm and not G.OVERLAY_MENU and not D.busy() then
      st.gm = now
      G.FUNCS.setup_run({config = {}})
      D.log('GUESTMENU open overlay=%s', tostring(G.OVERLAY_MENU ~= nil))
      return
    elseif st.gm and not st.gm_play and now - st.gm > 1.5 then
      st.gm_play = true
      G.FUNCS.start_setup_run({config = {}})
      D.log('GUESTMENU after play overlay=%s round=%d', tostring(G.OVERLAY_MENU ~= nil), G.GAME.round)
      return
    end
  end
  -- a person clicks unlock / discovery popups away; the bot does it after a moment
  if in_run() and G.OVERLAY_MENU and s ~= S.GAME_OVER and not D.bot_deck_window then
    st.overlay_t = st.overlay_t or now
    if now - st.overlay_t > 3 then
      st.overlay_t = nil
      D.log('BOT close overlay paused=%s', tostring(G.SETTINGS.paused))
      G.FUNCS.exit_overlay_menu()
    end
    return
  end
  st.overlay_t = nil
  if not in_run() or G.screenwipe or (G.SETTINGS.paused and not D.bot_deck_window) then return end
  local quiet = not D.busy()

  if D.args.quit_ante and G.GAME.round_resets.ante > D.args.quit_ante and s == S.BLIND_SELECT then
    -- test: a second run in the same session; the host starts it, the guest follows
    if D.args.test_newrun and (D.new_runs or 0) < 2 then
      if D.role ~= 'guest' and not st.newrun then
        st.newrun = true
        D.log('BOT newrun')
        G.FUNCS.start_run(nil, {stake = D.args.bot_stake or 1, seed = (D.args.seed or 'DUO') .. '2'})
      end
      return
    end
    D.log('BOT quit ante=%d', G.GAME.round_resets.ante); love.event.quit(); return
  end
  if s == S.SELECTING_HAND and D.wait_text and st.wait_logged ~= G.GAME.round then
    -- out of hands / won and waiting: input must stay free
    st.wait_logged = G.GAME.round
    D.log('BOT waiting r=%d locked=%s text=%s', G.GAME.round,
      tostring(G.CONTROLLER.locks.duo_wait ~= nil or G.CONTROLLER.locked == true), D.wait_text)
  end
  if s == S.SELECTING_HAND and idle() and not D.wait_text then
    if G.GAME.current_round.hands_left < 1 then return end
    -- test: the guest plays slowly, so the host runs out of hands first
    if D.args.test_slow and D.role == 'guest' and now < (st.slow_t or 0) then return end
    st.slow_t = now + (D.args.test_slow or 0)
    local pick, weak = bot_pick()
    -- test: with a Burnt Joker the guest discards first in every round
    local discard = (weak or (D.args.test_burnt and D.role == 'guest')) and G.GAME.current_round.discards_left > 0
      and G.GAME.current_round.hands_played == 0 and G.GAME.current_round.discards_used == 0
    if discard then
      table.sort(pick, function(a, b) return a:get_id() < b:get_id() end)
    end
    for _, c in ipairs(pick) do G.hand:add_to_highlighted(c, true) end
    if discard then G.FUNCS.discard_cards_from_highlighted(nil)
    else G.FUNCS.play_cards_from_highlighted(nil) end
    st.next = now + 1
  elseif s == S.ROUND_EVAL and quiet and G.round_eval then
    if not st.eval_t then st.eval_t = now end
    if now - st.eval_t > 1.5 then
      st.eval_t = nil
      G.FUNCS.cash_out({config = {button = 'cash_out'}})
      st.next = now + 1
    end
  elseif s == S.SHOP and quiet and G.shop and not G.CONTROLLER.locks.toggle_shop then
    if not st.shop_t then st.shop_t = now end
    -- test: use planets through the real use_card path (host: Pluto, then Black Hole; guest: Neptune)
    if D.args.test_planets and st.planet_round ~= G.GAME.round then
      st.planet_round = G.GAME.round
      st.planets = (st.planets or 0) + 1
      local list = D.role == 'guest' and {'c_neptune'} or {'c_pluto', 'c_black_hole'}
      local key = list[st.planets]
      if key then
        local card = create_card(key == 'c_black_hole' and 'Spectral' or 'Planet', G.consumeables, nil, nil, nil, nil,
          key, 'duotest')
        card:add_to_deck()
        G.consumeables:emplace(card)
        D.log('BOT use %s', key)
        G.FUNCS.use_card({config = {ref_table = card}})
        st.shop_t = now; st.next = now + 3
        return
      end
    end
    -- test: the host redeems Hieroglyph in its first ante 2 shop; once both are back at
    -- ante 2, the guest redeems Petroglyph (the voucher effect through the game's own
    -- Card:apply_to_run, as a bought voucher runs it)
    if D.args.test_ante and G.GAME.round_resets.ante == 2 and not st.ante_used then
      local key = D.role == 'host' and 'v_hieroglyph' or (D.ante_peer_seen and 'v_petroglyph')
      if key then
        st.ante_used = true
        D.log('BOT redeem %s ante=%d hands=%d discards=%d', key, G.GAME.round_resets.ante,
          G.GAME.round_resets.hands, G.GAME.round_resets.discards)
        Card.apply_to_run(nil, G.P_CENTERS[key])
        st.shop_t = now; st.next = now + 3
        return
      end
    end
    -- test: shared bank. Window 2, in its first shop, gets $10 (everybody should) and buys
    -- the first shop joker for the host through the plates (drag + hold)
    if D.args.test_bank and D.role == 'guest' and D.slot == 2 and not st.bank_done then
      local bs = st.bank or {t = now}
      st.bank = bs
      local host_p = D.host_peer()
      if now - bs.t > 30 then st.bank_done = true; D.log('BOT bank timeout'); D.test_give_card = nil; return end
      if not bs.stage and host_p and host_p.jok then
        ease_dollars(10)
        bs.stage = 1
        D.log('BOT bank +10 dollars=%s', num(G.GAME.dollars))
      elseif bs.stage == 1 and now - bs.t > 2 and G.shop_jokers and G.shop_jokers.cards[1] then
        local c = G.shop_jokers.cards[1]
        bs.card, bs.cost, bs.stage = c, c.cost, 2
        D.test_give_card, D.test_give_hold = c, host_p
        D.log('BOT buyfor start k=%s cost=%s dollars=%s drag=%s', c.config.center.key, tostring(c.cost), num(G.GAME.dollars), tostring(c.states.drag.can))
      elseif bs.stage == 2 and D.give_ui and D.give_ui.ready then
        D.test_give_card, D.test_give_hold = nil, nil
        bs.stage = 3
      elseif bs.stage == 3 and bs.card.removed then
        D.log('BOT buyfor done dollars=%s', num(G.GAME.dollars))
        st.bank_done = true
      end
      st.shop_t = now; st.next = now + 0.3
      if not st.bank_done then return end
    end
    -- test: giving jokers in the first shop. The guest gives the host a rented Juggler (+1
    -- hand size moves with it) and checks an Eternal joker is held back; once the host
    -- has the Juggler it gives the guest an Egg through the plates (forced drag + hold).
    if D.args.test_give and not st.give_done then
      local gs = st.give or {t = now}
      st.give = gs
      local host_p, guest_p = D.host_peer(), nil
      for _, P in ipairs(D.others()) do if P.slot == 2 then guest_p = P end end
      if now - gs.t > 40 then
        D.log('BOT give timeout stage=%s', tostring(gs.stage)); st.give_done = true; D.test_give_card = nil; return
      end
      if D.role == 'guest' and D.slot == 2 then
        if not gs.stage and host_p and host_p.jok then
          local c = create_card('Joker', G.jokers, nil, nil, nil, nil, 'j_juggler', 'duotest')
          c:set_rental(true)
          c:add_to_deck(); G.jokers:emplace(c)
          local e = create_card('Joker', G.jokers, nil, nil, nil, nil, 'j_joker', 'duotest')
          e:set_eternal(true)
          e:add_to_deck(); G.jokers:emplace(e)
          gs.stage, gs.card = 1, c
          D.log('BOT give prepare hand=%d', G.hand.config.card_limit)
        elseif gs.stage == 1 then
          gs.stage = 2
          D.log('BOT give eternal blocked=%s', tostring(D.give_block(G.jokers.cards[#G.jokers.cards], host_p)))
          D.give(gs.card, host_p)
        elseif gs.stage == 2 and gs.card.removed then
          gs.stage = 3
          D.log('BOT give after hand=%d jokers=%d', G.hand.config.card_limit, #G.jokers.cards)
        elseif gs.stage == 3 and gs.egg_seen then
          -- a consumable and a playing card too
          local t = create_card('Tarot', G.consumeables, nil, nil, nil, nil, 'c_fool', 'duotest')
          t:add_to_deck(); G.consumeables:emplace(t)
          local p = create_playing_card({front = G.P_CARDS.S_A, center = G.P_CENTERS.c_base}, G.hand, true, true)
          D.log('BOT give more cons=%s card=%s', tostring(D.give_block(t, host_p)), tostring(D.give_block(p, host_p)))
          D.give(t, host_p); D.give(p, host_p)
          gs.stage, gs.t3, gs.more = 4, now, {t, p}
        elseif gs.stage == 4 and gs.more[1].removed and gs.more[2].removed then
          D.log('BOT give more done deck=%d', #G.playing_cards)
          -- then a card from the deck window: open it, drag a copy over the host's plate
          G.FUNCS.deck_info()
          D.bot_deck_window = true
          gs.stage, gs.t4 = 5, now
        elseif gs.stage == 5 and now - gs.t4 > 1 then
          for _, c in pairs(G.I.CARD) do
            if c.duo_orig and not c.duo_giving then gs.copy, gs.orig = c, c.duo_orig; break end
          end
          D.log('BOT give deck copy=%s overlay=%s', tostring(gs.copy ~= nil), tostring(G.OVERLAY_MENU ~= nil))
          if not gs.copy then st.give_done = true; D.bot_deck_window = nil; return end
          D.test_give_card, D.test_give_hold = gs.copy, host_p
          gs.stage = 6
        elseif gs.stage == 6 and D.give_ui and D.give_ui.ready then
          D.log('BOT give deck release')
          D.test_give_card, D.test_give_hold = nil, nil
          gs.stage = 7
        elseif gs.stage == 7 and gs.orig.removed then
          D.log('BOT give deck done deck=%d limit=%d', #G.playing_cards, G.deck.config.card_limit)
          if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
          D.bot_deck_window = nil
          st.give_done = true
        end
        for _, c in ipairs(G.jokers.cards) do if c.config.center.key == 'j_egg' then gs.egg_seen = true end end
      elseif D.role == 'host' then
        local has = false
        for _, c in ipairs(G.jokers.cards) do if c.config.center.key == 'j_juggler' then has = true end end
        if not gs.stage and has and guest_p and guest_p.jok then
          local c = create_card('Joker', G.jokers, nil, nil, nil, nil, 'j_egg', 'duotest')
          c:add_to_deck(); G.jokers:emplace(c)
          gs.stage, gs.card, gs.t2 = 1, c, now
          D.test_give_card = c
          D.log('BOT give ui start hand=%d', G.hand.config.card_limit)
        elseif gs.stage == 1 and now - gs.t2 > 6 and not D.test_give_hold then
          D.test_give_hold = guest_p
        elseif gs.stage == 1 and D.give_ui and D.give_ui.ready then
          -- let go over the full plate
          D.log('BOT give ui release')
          D.test_give_card, D.test_give_hold = nil, nil
          gs.stage = 2
        elseif gs.stage == 2 and gs.card.removed then
          st.give_done = true
          D.log('BOT give ui done')
        end
      else
        st.give_done = true
      end
      st.shop_t = now; st.next = now + 0.3
      if not st.give_done then return end
    end
    -- test: fill the joker slots with random jokers in each shop (long runs that look like
    -- a person's: per-frame joker updates, more scoring)
    if D.args.test_jokers and st.jk_round ~= G.GAME.round and #G.jokers.cards < math.min(D.args.test_jokers, G.jokers.config.card_limit) then
      st.jk_round = G.GAME.round
      while #G.jokers.cards < math.min(D.args.test_jokers, G.jokers.config.card_limit) do
        local card = create_card('Joker', G.jokers, nil, nil, nil, nil, nil, 'duotest')
        card:add_to_deck()
        G.jokers:emplace(card)
        D.log('BOT joker %s', tostring(card.ability.name))
      end
      st.shop_t = now; st.next = now + 2
      return
    end
    -- test: rearrange the jokers with the gamepad (hold A on a joker, D-pad left/right,
    -- release), N moves per shop, the way a person shuffles them (playtest: the guest window
    -- lost frames fast while a player did this)
    if D.args.test_pad and #G.jokers.cards >= 2 and st.pad_round ~= G.GAME.round then
      local pad = G.CONTROLLER.keyboard_controller
      local ps = st.pad
      if not ps then
        st.pad = {moves = 0, dir = 'dpright', tries = 0}
        G.CONTROLLER:snap_to({node = G.jokers.cards[1]})
        st.next = now + 0.3
        return
      end
      local f0 = G.CONTROLLER.focused.target
      if not ps.held and not (f0 and f0.area == G.jokers) then
        -- focus follows the cursor a frame later; walk up to the jokers with the D-pad
        ps.tries = ps.tries + 1
        if ps.tries > 12 then
          D.log('BOT pad no joker focus (%s)', tostring(f0 and (f0.ability and f0.ability.name or f0.config and f0.config.id)))
          st.pad, st.pad_round = nil, G.GAME.round
          return
        end
        if ps.tries % 3 == 0 then G.CONTROLLER:snap_to({node = G.jokers.cards[1]})
        else love.gamepadpressed(pad, 'dpup'); love.gamepadreleased(pad, 'dpup') end
        st.next = now + 0.3
        return
      end
      if not ps.held then
        D.log('BOT pad start focus=%s', tostring(f0 and f0.ability and f0.ability.name))
        ps.held = true
        love.gamepadpressed(pad, 'a')
        st.next = now + 0.3
        return
      end
      if ps.moves < D.args.test_pad then
        ps.moves = ps.moves + 1
        local f = G.CONTROLLER.focused.target
        if f and f.rank then
          if f.rank >= #G.jokers.cards then ps.dir = 'dpleft' elseif f.rank <= 1 then ps.dir = 'dpright' end
        end
        love.gamepadpressed(pad, ps.dir); love.gamepadreleased(pad, ps.dir)
        st.next = now + 0.15
        return
      end
      love.gamepadreleased(pad, 'a')
      D.log('BOT pad done moves=%d dragging=%s', ps.moves, tostring(G.CONTROLLER.dragging.target ~= nil))
      st.pad, st.pad_round = nil, G.GAME.round
      st.shop_t = now; st.next = now + 1
      return
    end
    -- test: after the Orbital skip, count the hand levels the tags gave and any Orbital
    -- Tag that never fired
    if D.args.test_orbital and not st.orb_checked then
      st.orb_checked = true
      local extra, left = 0, 0
      for _, h in pairs(G.GAME.hands) do extra = extra + (h.level - 1) end
      for _, t in ipairs(G.GAME.tags) do if t.key == 'tag_orbital' and not t.triggered then left = left + 1 end end
      D.log('BOT orbital extra_levels=%d unfired=%d tags=%d', extra, left, #G.GAME.tags)
    end
    -- test: the guest gets a Burnt Joker (first discard of a round levels that hand); with
    -- levels=all the host must get the same level
    if D.args.test_burnt and D.role == 'guest' and not st.burnt then
      st.burnt = true
      local card = create_card('Joker', G.jokers, nil, nil, nil, nil, 'j_burnt', 'duotest')
      card:add_to_deck()
      G.jokers:emplace(card)
      D.log('BOT burnt joker given')
    end
    -- test: in the first shop of the second run, no secret hand from the first run is known
    if D.args.test_newrun and (D.new_runs or 0) >= 2 and not st.nr_checked then
      st.nr_checked = true
      local v = G.GAME.hands['Five of a Kind']
      D.log('BOT newrun check visible=%s played=%s known=%s', tostring(v.visible), tostring(v.played),
        tostring(D.peer_known['Five of a Kind'] or false))
    end
    -- test: the guest "finds" Five of a Kind in its first shop; the host checks that
    -- Planet X is now in its own planet pool
    if D.args.test_secret and D.role == 'guest' and not st.secret then
      st.secret = true
      G.GAME.hands['Five of a Kind'].visible = true
      G.GAME.hands['Five of a Kind'].played = 1
      D.log('BOT secret Five_of_a_Kind')
    end
    if D.args.test_secret and D.role == 'host' and D.peer_known['Five of a Kind'] and not st.pool then
      st.pool = true
      local pool = get_current_pool('Planet')
      local found = false
      for _, k in ipairs(pool) do if k == 'c_planet_x' then found = true end end
      D.log('BOT pool planet_x=%s visible=%s', tostring(found), tostring(G.GAME.hands['Five of a Kind'].visible))
    end
    -- test: the guest lingers in the shop so the host clicks select too early, or the
    -- host lingers so the guest reaches the blind screen first
    local stay = 1 + (D.role == 'guest' and D.args.test_shop_lag or 0)
      + (D.role == 'host' and D.args.test_host_shop_lag or 0)
    if now - st.shop_t > stay then st.shop_t = nil; G.FUNCS.toggle_shop(nil); st.next = now + 1 end
  elseif D.is_pack_state(s) and quiet and G.pack_cards then
    -- test: stay in a pack a while like a person picking cards (the partner meanwhile
    -- sits idle on its blind screen, which is when a received pack tag fires there)
    if D.args.test_pack_lag and not (D.args.test_view and D.args.test_tags and D.role == 'guest') then
      st.pack_t = st.pack_t or now
      if now - st.pack_t < D.args.test_pack_lag then return end
    end
    st.pack_t = nil
    D.log('BOT pack skip state=%s', tostring(s))
    G.FUNCS.skip_booster(nil); st.next = now + 1
  elseif s == S.BLIND_SELECT and quiet and G.blind_select and D.role == 'guest' and D.args.test_reroll
    and G.GAME.blind_on_deck == 'Boss' and G.GAME.round_resets.ante == 2 and not st.rerolled then
    -- test: the guest rerolls the boss at ante 2 the way the voucher button does (pays $10)
    st.rerolled = true
    D.log('BOT reroll guest dollars=%s', tostring(G.GAME.dollars))
    G.FUNCS.reroll_boss({})
    st.next = now + 2
  elseif s == S.BLIND_SELECT and quiet and G.blind_select and D.role == 'guest' and D.args.test_wish then
    -- test: the guest presses a real button once per blind (skip on Small, select on the
    -- others); the host must see it
    local od = G.GAME.blind_on_deck
    local wkey = G.GAME.round .. od
    local opt = G.blind_select_opts and G.blind_select_opts[string.lower(od)]
    local skip = od == 'Small'
    local btn = opt and (skip and D.find_uie(opt.UIRoot, function(n) return n.config and n.config.button == 'skip_blind' end)
      or opt:get_UIE_by_ID('select_blind_button'))
    if btn and st.wished ~= wkey then
      st.wished = wkey
      D.log('BOT wish click r=%d d=%s a=%s', G.GAME.round, od, skip and 'skip' or 'sel')
      btn:click()
    end
  elseif s == S.BLIND_SELECT and quiet and G.blind_select and D.role ~= 'guest' then
    -- test: the host rerolls the boss at ante 1 (as Boss Tag does, free), then gives the
    -- guest time to take it; at ante 2 it waits for the guest's reroll before selecting
    if D.args.test_reroll and D.role == 'host' and G.GAME.blind_on_deck == 'Boss' then
      local ante = G.GAME.round_resets.ante
      if ante == 1 and not st.rerolled then
        st.rerolled, st.reroll_t = true, now
        D.log('BOT reroll host (tag)')
        G.from_boss_tag = true
        G.FUNCS.reroll_boss({})
        return
      end
      if ante == 1 and now - (st.reroll_t or 0) < 4 then return end
      if ante == 2 and not (D.boss_override and D.boss_override.key == G.GAME.round_resets.blind_choices.Boss
        and not st.boss2_ok) then
        st.boss2_t = st.boss2_t or now
        if now - st.boss2_t < 15 and not st.boss2_ok then return end
      end
      if ante == 2 then st.boss2_ok = true end
    end
    -- test: give the guest's wish time to arrive, then act
    if D.args.test_wish and D.role == 'host' and D.peer_ready() and not D.wish then
      local wkey = G.GAME.round .. G.GAME.blind_on_deck
      if st.wish_key ~= wkey then st.wish_key = wkey; st.wish_t = now end
      if now - st.wish_t < 5 then return end
    end
    if D.args.test_wish and D.wish then
      -- leave the wish on screen a moment (screenshot check), then act
      if not st.wish_seen_t or st.wish_seen_key ~= G.GAME.round .. G.GAME.blind_on_deck then
        st.wish_seen_t, st.wish_seen_key = now, G.GAME.round .. G.GAME.blind_on_deck
        D.log('BOT sees wish a=%s d=%s', D.wish.a, D.wish.d)
      end
      if now - st.wish_seen_t < 4 then return end
    end
    local od = G.GAME.blind_on_deck
    -- with --duo-test-shop-lag the host presses the real on-screen button (one_press),
    -- once too early while the guest shops, then again when the guest is ready
    local opt = G.blind_select_opts and G.blind_select_opts[string.lower(od)]
    local btn = D.args.test_shop_lag and opt and opt:get_UIE_by_ID('select_blind_button')
    if D.role == 'host' and not D.peer_ready() then
      local in_shop = false
      for _, P in ipairs(D.others()) do if P.phase == 'shop' then in_shop = true end end
      if btn and in_shop and st.early ~= G.GAME.round then
        st.early = G.GAME.round
        D.log('BOT early click r=%d', G.GAME.round)
        btn:click()
      end
      return
    end
    if od == 'Small' and G.GAME.round_resets.ante == ((D.args.test_tags or D.args.test_orbital) and 1 or 2) and not st.skipped then
      st.skipped = true
      G.FUNCS.skip_blind({UIBox = G.blind_select_opts.small})
    elseif btn then
      D.log('BOT click select r=%d disabled=%s', G.GAME.round, tostring(btn.disable_button == true))
      btn:click()
    else
      local key = G.GAME.round_resets.blind_choices[od]
      G.FUNCS.select_blind(D.blind_button(key))
    end
    st.next = now + 1.5
  end
end

------------------------------------------------------------ main loop hooks
-- Spectator effects. The sender emits presentation data only, never scoring actions.
do
  local sounds={}
  for key in string.gmatch('button cancel card1 card3 cardFan2 cardSlide1 cardSlide2 chips1 chips2 coin1 coin2 coin3 coin4 coin5 coin6 coin7 crumple1 crumple2 crumple3 crumple4 crumple5 crumpleLong1 crumpleLong2 explosion1 explosion_buildup1 explosion_release1 foil1 foil2 generic1 glass1 glass2 glass3 glass4 glass5 glass6 gold_seal gong highlight1 highlight2 holo1 magic_crumple magic_crumple2 magic_crumple3 multhit1 multhit2 negative other1 paper1 polychrome1 slice1 tarot1 tarot2 timpani whoosh whoosh1 whoosh2 whoosh_long win','%S+') do sounds[key]=true end
  local function clamp(n,lo,hi,default)
    if type(n)~='number' or n~=n then return default end
    return math.max(lo,math.min(hi,n))
  end
  local function active()
    return D.active and D.cfg.view~='off' and next(D.watchers) and not D.building_copy and not D.fxCopy and not G.OVERLAY_MENU and in_run()
  end
  local function sendEffect(e)
    local q=D.fxQueue
    if not q then q={};D.fxQueue=q end
    if #q<96 then q[#q+1]=e end
  end
  local function shown(c)
    return type(c)=='table' and c.sort_id and not c.duo_view and not c.REMOVED and c.facing~='back' and c.sprite_facing~='back'
  end
  local nativeSound=play_sound
  function play_sound(code,pitch,volume,...)
    if sounds[code] and active() then
      local mix=G.SETTINGS.SOUND or {}
      local muted=G.F_MUTE or (mix.volume or 100)<=.001 or (mix.game_sounds_volume or 100)<=.001
      sendEffect({k='s',n=code,p=pitch,v=volume,muted=muted or nil})
    end
    return nativeSound(code,pitch,volume,...)
  end
  local nativeJuice=Card.juice_up
  function Card:juice_up(...)
    local result=nativeJuice(self,...)
    if self.juice and shown(self) and active() and not G.SETTINGS.reduced_motion then
      sendEffect({k='j',id=self.sort_id,a=self.juice.scale_amt,r=self.juice.r_amt})
    end
    return result
  end
  local nativeAttention=attention_text
  function attention_text(a,...)
    if a and shown(a.major) and active() and (type(a.text)=='string' or type(a.text)=='number') then
      local col=a.backdrop_colour or G.C.FILTER or G.C.GOLD
      local text=tostring(a.text)
      if #text>0 and #text<=100 and type(col)=='table' then
        sendEffect({k='t',id=a.major.sort_id,txt=text,c={col[1],col[2],col[3]},above=a.align=='tm',scale=a.scale,
          life=((tonumber(a.hold) or .25)+.32)/math.max(1,tonumber(G.SPEEDFACTOR) or 1)})
      end
    end
    return nativeAttention(a,...)
  end
  function D.playEffects(v,events)
    if v~=D.view or v.deck or v.info or G.OVERLAY_MENU or not v.cards or type(events)~='table' then return end
    local localPair=(v.P.ls and v.P.ls>0) or (D.args.guest and v.P.slot==1)
    local now=love.timer.getTime()
    local count=0
    for i=1,math.min(96,#events) do
      local e=events[i]
      if type(e)=='table' then
        local c=v.cards[e.id]
        if e.k=='s' and sounds[e.n] and (not localPair or e.muted==true) and count<24 then
          count=count+1
          nativeSound(e.n,clamp(e.p,.15,4,1),clamp(e.v,0,2,1))
        elseif c and c.duo_view and not c.REMOVED and not c.duoMasked and c.VT then
          if e.k=='j' and not G.SETTINGS.reduced_motion then
            Moveable.juice_up(c,clamp(e.a,0,.85,.15),clamp(e.r,-.8,.8,0))
          elseif e.k=='t' and type(e.txt)=='string' and #e.txt<=100 and type(e.c)=='table' then
            v.fxLabels=v.fxLabels or {}
            if #v.fxLabels>=32 then table.remove(v.fxLabels,1) end
            v.fxLabels[#v.fxLabels+1]={card=c,txt=e.txt,above=e.above,t=now,
              life=clamp(e.life,.19,1.2,.42),scale=clamp(e.scale,.45,1.4,1),
              col={clamp(e.c[1],0,1,.4),clamp(e.c[2],0,1,.4),clamp(e.c[3],0,1,.6)}}
          end
        end
      end
    end
  end
  function D.drawEffects(v,lg,font)
    local now=love.timer.getTime()
    local u=G.TILESCALE*G.TILESIZE
    for i=#v.fxLabels,1,-1 do
      local e=v.fxLabels[i]
      local c=e.card
      local a=(now-e.t)/e.life
      if a>=1 or c.REMOVED or c.duoMasked or not c.VT then
        table.remove(v.fxLabels,i)
      else
        local t=c.VT
        local alpha=math.min(1,(1-a)*4)
        local pulse=G.SETTINGS.reduced_motion and 1 or (1+.17*math.sin(math.min(1,a*3)*3.14159))
        local scale=math.min(.53*e.scale*u/font:getHeight(),2.7*u/math.max(1,font:getWidth(e.txt)))*pulse
        local w,h=font:getWidth(e.txt)*scale,font:getHeight()*scale
        local room=G.ROOM and G.ROOM.T or {x=0,y=0}
        local x=(t.x+t.w*.5+room.x)*u
        local off=u*(.19+(G.SETTINGS.reduced_motion and 0 or .24*a))+h*.5
        local y=room.y*u+(e.above and (t.y*u-off) or ((t.y+t.h)*u+off))
        local col=e.col
        lg.setColor(.04,.05,.09,.56*alpha)
        lg.rectangle('fill',x-w*.5-u*.09,y-h*.5,w+u*.18,h+u*.11,u*.08,u*.08)
        lg.setColor(col[1],col[2],col[3],alpha)
        lg.rectangle('fill',x-w*.5-u*.09,y-h*.5-u*.06,w+u*.18,h+u*.11,u*.08,u*.08)
        lg.setColor(1,1,1,alpha)
        lg.print(e.txt,x-w*.5,y-h*.5,0,scale,scale)
      end
    end
  end
end


local orig_load = love.load
function love.load(...)
  orig_load(...)
  if D.args.window then
    local ok, err = pcall(D.place, D.args.window)
    if not ok then D.log('ERR place %s', tostring(err)) end
  end
  if D.args.guest then D.start_guest() elseif D.args.join then D.start_guest(D.args.join)
  elseif D.args.host then D.start_host()
  elseif D.args.two_windows then G.FUNCS.duo_two_windows_go() end
  D.log('loaded v%s socket=%s guest=%s host=%s bot=%s', D.VERSION, tostring(socket_ok),
    tostring(D.args.guest), tostring(D.args.host), tostring(D.args.bot))
  for i, j in ipairs(love.joystick.getJoysticks()) do
    D.log('joystick %d name=%s gamepad=%s', i, j:getName(), tostring(j:isGamepad()))
  end
end

-- Test (--duo-test-lang <code>): switch the game to that language, then show the CO-OP
-- menu, the "What is shared" submenu and a few toasts, logging LANGTEST lines so a
-- script can take screenshots.
D.langst = {stage = 0}
function D.lang_test()
  local st, now = D.langst, love.timer.getTime()
  local code = D.args.test_lang
  if st.stage == 0 then
    if not D.lang_menu_ready() then return end
    if G.SETTINGS.language ~= code then
      D.log('LANGTEST switch %s -> %s', tostring(G.SETTINGS.language), code)
      G.FUNCS.change_lang({config = {ref_table = G.LANGUAGES[code]}})
    end
    st.stage, st.t = 1, now
  elseif st.stage == 1 then
    if G.SETTINGS.language ~= code or not D.lang_menu_ready() then return end
    -- the menu as a player sees it before starting co-op
    D.stop()
    G.FUNCS.duo_menu()
    D.toast(string.format(L('wish_sel'), localize({type = 'name_text', set = 'Blind', key = 'bl_small'})))
    D.toast(string.format(L('peer_level'), localize('Flush', 'poker_hands'), 3))
    D.log('LANGTEST menu %s', code)
    st.stage, st.t = 2, now
  elseif st.stage == 2 and now - st.t > 3 then
    G.FUNCS.duo_shared_menu()
    D.toast(L('won_wait'))
    D.toast(L('other_run'))
    D.log('LANGTEST shared %s', code)
    st.stage, st.t = 3, now
  elseif st.stage == 3 and now - st.t > 3 then
    G.FUNCS.duo_share_menu()
    D.toast(string.format(L('give_got'), L('host_name'), localize({type = 'name_text', set = 'Joker', key = 'j_joker'})))
    D.toast(string.format(L('mods_diff'), L('host_name'), 'Steamodded@1.0', '-'))
    D.log('LANGTEST share %s', code)
    st.stage, st.t = 31, now
  elseif st.stage == 31 and now - st.t > 3 then
    G.FUNCS.duo_windows_menu()
    D.toast(string.format(L('peer_joined'), string.format(L('player_n'), 3)))
    D.log('LANGTEST windows %s', code)
    st.stage, st.t = 32, now
  elseif st.stage == 32 and now - st.t > 3 then
    G.FUNCS.duo_join_menu()
    D.join_set('26.12.34.56')
    D.log('LANGTEST join %s', code)
    st.stage, st.t = 4, now
  elseif st.stage == 4 and now - st.t > 3 then
    -- a host open to the network: the menu shows this PC's addresses
    D.args.bind = '*'
    D.start_host()
    G.FUNCS.duo_menu()
    D.log('LANGTEST hostmenu %s', code)
    st.stage, st.t = 5, now
  elseif st.stage == 5 and now - st.t > 3 then
    D.log('LANGTEST done %s', code)
    st.stage = 6
  end
end

-- Where UIBoxes, Particles and DynaTexts are made (the 2 nearest callers outside the
-- class itself): a census of G.MOVEABLES by creation site shows what is never removed.
local function remember_site(cls)
  if not cls or not cls.init then return end
  local orig = cls.init
  cls.init = function(self, ...)
    local r = orig(self, ...)
    local parts = {}
    for lv = 3, 6 do
      local info = debug.getinfo(lv, 'Sl')
      if not info then break end
      local src = info.short_src or '?'
      if not src:find('engine/') then parts[#parts + 1] = src .. ':' .. tostring(info.currentline) end
      if #parts >= 2 then break end
    end
    self.duo_src = table.concat(parts, '<')
    return r
  end
end
remember_site(UIBox)
remember_site(Particles)
remember_site(DynaText)

-- Two leaks of the game itself (bot census of G.MOVEABLES over a long run, both windows):
-- - Blind:defeat makes a new Particles in self.children.particles without removing the
--   previous one; the blind object lives through the run, so one Particles per blind stays
--   in G.MOVEABLES (updated every frame).
-- - The Cash Out button is its own UIBox with major = G.round_eval; cash_out removes
--   G.round_eval, not the button, so one button (with its texts) stays per round.
-- Remove the old particles first, and sweep UIBoxes whose major was removed when the
-- shop opens.
local orig_blind_defeat = Blind.defeat
function Blind:defeat(silent)
  local old = self.children and self.children.particles
  if old and not old.REMOVED then pcall(function() old:remove() end) end
  return orig_blind_defeat(self, silent)
end

function D.sweep_orphans()
  local n = 0
  for i = #G.I.UIBOX, 1, -1 do
    local b = G.I.UIBOX[i]
    local major = b and b.role and b.role.major
    if major and major ~= b and major.REMOVED and not b.REMOVED then
      pcall(function() b:remove() end)
      n = n + 1
    end
  end
  if n > 0 then D.log('SWEEP removed %d UIBoxes whose major was gone', n) end
end

-- UI elements left behind. Playtest 3 (guest window, gamepad over Parsec, jokers moved
-- around many times): G.MOVEABLES grew to 8000+ UIElements while UIBoxes stayed at ~20,
-- and the game's update took 40-60 ms a frame; the host window (mouse) stayed at ~1000.
-- Bots in gamepad mode did not reproduce it. Every 10 s: take out of G.MOVEABLES (the list
-- Game:update moves and updates every frame) the UIElements whose UIBox was removed, and
-- those no longer in their parent's children for two checks in a row. Only the list entry
-- goes; the element's objects are not touched, so nothing still shown can break.
D.leak = {n = 0, kinds = {}}
function D.sweep_ui_leaks()
  local keep, gone = {}, 0
  for _, m in ipairs(G.MOVEABLES) do
    local drop = false
    if getmetatable(m) == UIElement then
      local box = m.UIBox
      if box and box.REMOVED then
        drop = 'deadbox'
      elseif m.parent and m.parent.children and m ~= (box and box.UIRoot) then
        local found = false
        for _, c in pairs(m.parent.children) do if c == m then found = true; break end end
        if not found then
          if m.duo_detached then drop = 'detached' else m.duo_detached = true end
        else
          m.duo_detached = nil
        end
      end
    end
    if drop then
      gone = gone + 1
      -- a dead box's element is gone for good; a detached one keeps its state in case
      -- something still holds it
      if drop == 'deadbox' then m.REMOVED = true end
      local k = drop .. '@' .. tostring(m.UIBox and m.UIBox.duo_src or '?')
      D.leak.kinds[k] = (D.leak.kinds[k] or 0) + 1
    else
      keep[#keep + 1] = m
    end
  end
  if gone > 0 then
    for i = #G.MOVEABLES, 1, -1 do G.MOVEABLES[i] = nil end
    for i, m in ipairs(keep) do G.MOVEABLES[i] = m end
    D.leak.n = D.leak.n + gone
  end
  -- G.STAGE_OBJECTS[G.STAGE] keeps every object made in this stage until the stage ends
  -- (back to the menu). Removed ones that stay in it (the sweep above marks dead box
  -- elements REMOVED; some boxes leave theirs) pile up: Node:remove searches this list
  -- linearly on every removal, so each removal got slower over a session. Playtest 0.7.4,
  -- 2 h: 25k removed UI elements, 6k removed UIBoxes, 500 removed cards held there,
  -- 200+ MB of Lua memory, frame drops. Drop the removed ones.
  local list = G.STAGE_OBJECTS and G.STAGE_OBJECTS[G.STAGE]
  if list then
    local n, kept = #list, 0
    for i = 1, n do
      local o = list[i]
      if o and not o.REMOVED then
        kept = kept + 1
        list[kept] = o
      end
    end
    for i = n, kept + 1, -1 do list[i] = nil end
    if n > kept then
      D.leak.stage = (D.leak.stage or 0) + (n - kept)
      D.leak.kinds['stage_removed'] = (D.leak.kinds['stage_removed'] or 0) + (n - kept)
    end
    D.leak.stage_size = kept
  end
end

-- Performance line in the log once a minute (playtest: the window driven over Parsec
-- dropped from 144 to ~20 fps over two hours). Frame times, where the time goes (game
-- update / game draw / mod), Lua memory and the game's object counts, so a slow
-- window's log shows what grows.
D.perf = {frames = 0, worst = 0, t_game = 0, t_draw = 0, t_mod = 0, t_modd = 0, t0 = nil}
local clock = love.timer.getTime
-- Walk everything reachable from _G (tables, and the upvalues of functions, e.g. event
-- callbacks) and count tables by the path they were first reached by, two levels deep
-- ("G.CONTROLLER", "G.I.CARD"...). Also counts objects by class, and objects that the game
-- has removed (REMOVED) but something still holds.
function D.heap_census()
  local t0 = love.timer.getTime()
  local before = collectgarbage('count')
  collectgarbage('collect')
  local after = collectgarbage('count')
  local seen = {}
  local qt, qp, qn, i = {}, {}, 0, 0
  local function push(v, path)
    local tv = type(v)
    if (tv == 'table' or tv == 'function') and not seen[v] then
      seen[v] = true
      qn = qn + 1
      qt[qn], qp[qn] = v, path
    end
  end
  push(_G, '_G')
  local by_path, by_class, removed = {}, {}, {}
  local classes = {Card = Card, CardArea = CardArea, UIBox = UIBox, UIElement = UIElement, Sprite = Sprite,
    AnimatedSprite = AnimatedSprite, DynaText = DynaText, Particles = Particles, Moveable = Moveable,
    Blind = Blind, Tag = Tag, Event = Event, Node = Node}
  local cname = {}
  for k, v in pairs(classes) do if v then cname[v] = k end end
  local getup = debug.getupvalue
  while i < qn do
    i = i + 1
    local v, path = qt[i], qp[i]
    qt[i], qp[i] = nil, nil
    local depth = select(2, path:gsub('%.', ''))
    if type(v) == 'table' then
      by_path[path] = (by_path[path] or 0) + 1
      local mt = getmetatable(v)
      local cn = mt and cname[mt]
      if cn then
        by_class[cn] = (by_class[cn] or 0) + 1
        if rawget(v, 'REMOVED') then removed[cn .. '@' .. path] = (removed[cn .. '@' .. path] or 0) + 1 end
      end
      for k, x in next, v do
        if type(x) == 'table' or type(x) == 'function' then
          push(x, (depth < 2 and type(k) == 'string') and (path .. '.' .. k) or path)
        end
        if type(k) == 'table' then push(k, path) end
      end
      if mt then push(mt, path) end
    else
      for u = 1, 60 do
        local name, x = getup(v, u)
        if not name then break end
        push(x, path)
      end
    end
  end
  local function top(t, n)
    local l = {}
    for k, c in pairs(t) do l[#l + 1] = {k, c} end
    table.sort(l, function(a, b) return a[2] > b[2] end)
    local out = {}
    for j = 1, math.min(n, #l) do out[j] = l[j][1] .. '=' .. l[j][2] end
    return table.concat(out, ' ')
  end
  D.log('CENSUS mem_kb before=%.0f after_gc=%.0f objects=%d %.1fs', before, after, qn, love.timer.getTime() - t0)
  D.log('CENSUS paths %s', top(by_path, 20))
  D.log('CENSUS classes %s', top(by_class, 14))
  D.log('CENSUS removed-but-held %s', top(removed, 12))
  seen, qt, qp = nil, nil, nil
  collectgarbage('collect')
end

function D.perf_update(dt)
  local p = D.perf
  local now = clock()
  p.t0 = p.t0 or now
  p.frames = p.frames + 1
  if dt > p.worst then p.worst = dt end
  if now - p.t0 < 60 then return end
  local span = now - p.t0
  local counts = {}
  for _, k in ipairs({'NODE', 'MOVEABLE', 'SPRITE', 'UIBOX', 'CARD', 'CARDAREA', 'POPUP', 'PARTICLE'}) do
    local t = G.I and G.I[k]
    counts[#counts + 1] = k:lower() .. '=' .. (t and #t or -1)
  end
  local events = 0
  for _, q in pairs(G.E_MANAGER and G.E_MANAGER.queues or {}) do events = events + #q end
  -- what Game:update walks every frame: G.MOVEABLES (every Moveable, UI elements too),
  -- G.ANIMATIONS, the stage objects; the controller's lock table
  local function n(t) local c = 0; for _ in pairs(t or {}) do c = c + 1 end; return c end
  counts[#counts + 1] = 'moveables=' .. n(G.MOVEABLES)
  counts[#counts + 1] = 'anims=' .. n(G.ANIMATIONS)
  counts[#counts + 1] = 'stage=' .. n(G.STAGE_OBJECTS and G.STAGE_OBJECTS[G.STAGE])
  counts[#counts + 1] = 'locks=' .. n(G.CONTROLLER and G.CONTROLLER.locks)
  counts[#counts + 1] = 'jokers=' .. (G.jokers and #G.jokers.cards or -1)
  counts[#counts + 1] = 'deck=' .. (G.playing_cards and #G.playing_cards or -1)
  local C = G.CONTROLLER or {}
  local reg = 0
  for _, r in pairs(C.button_registry or {}) do reg = reg + #r end
  counts[#counts + 1] = 'reg=' .. reg
  counts[#counts + 1] = 'coll=' .. n(C.collision_list)
  counts[#counts + 1] = 'held=' .. n(C.held_button_times) .. '/' .. n(C.held_key_times)
  counts[#counts + 1] = 'cstack=' .. n(C.cursor_context and C.cursor_context.stack)
  counts[#counts + 1] = 'fstack=' .. n(C.focus_cursor_stack)
  counts[#counts + 1] = 'drawhash=' .. n(G.DRAW_HASH)
  counts[#counts + 1] = 'pad=' .. tostring(C.HID and C.HID.controller)
  -- what G.MOVEABLES holds, by class (Sprite: by atlas), top 8
  local classes = {Card = Card, CardArea = CardArea, UIBox = UIBox, UIElement = UIElement, Sprite = Sprite,
    AnimatedSprite = AnimatedSprite, DynaText = DynaText, Particles = Particles, Moveable = Moveable, Blind = Blind}
  local byname = {}
  for k, v in pairs(classes) do if v then byname[v] = k end end
  local census = {}
  for _, m in pairs(G.MOVEABLES or {}) do
    local name = byname[getmetatable(m)] or '?'
    if name == 'Sprite' or name == 'AnimatedSprite' then
      name = name .. ':' .. tostring(m.atlas and m.atlas.name or '?')
    end
    if m.duo_src and (name == 'UIBox' or name == 'Particles' or name == 'DynaText') then name = name .. '@' .. m.duo_src end
    if name == 'UIElement' then
      -- which box it belongs to, and whether that box or its parent chain is still alive
      local box = m.UIBox
      local dead = (not box) and 'nobox' or (box.REMOVED and 'deadbox') or nil
      if not dead and m.parent and m.parent.children then
        local found = false
        for _, c in pairs(m.parent.children) do if c == m then found = true; break end end
        if not found then dead = 'detached' end
      end
      name = 'UIE' .. (dead and (':' .. dead) or '') .. '@' .. tostring(box and box.duo_src or '?')
    end
    census[name] = (census[name] or 0) + 1
  end
  local cl = {}
  for k, c in pairs(census) do cl[#cl + 1] = {k, c} end
  table.sort(cl, function(x, y) return x[2] > y[2] end)
  local top = {}
  for i = 1, math.min(14, #cl) do top[#top + 1] = cl[i][1] .. '=' .. cl[i][2] end
  D.log('MOVE %s', table.concat(top, ' '))
  if D.leak.n > 0 then
    local kl = {}
    for k, c in pairs(D.leak.kinds) do kl[#kl + 1] = k .. '=' .. c end
    D.log('LEAK swept %d UI elements this minute: %s', D.leak.n, table.concat(kl, ' '))
    D.leak = {n = 0, kinds = {}}
  end
  local info = love.filesystem.getInfo(LOG_FILE)
  D.log('PERF fps=%.1f worst_ms=%.0f game_ms=%.2f draw_ms=%.2f mod_ms=%.2f mod_draw_ms=%.2f mem_kb=%.0f events=%d %s focus=%s speed=%s log_kb=%.0f',
    p.frames / span, p.worst * 1000, p.t_game * 1000 / p.frames, p.t_draw * 1000 / p.frames, p.t_mod * 1000 / p.frames, p.t_modd * 1000 / p.frames,
    collectgarbage('count'), events, table.concat(counts, ' '), tostring(love.window.hasFocus()),
    tostring(G.SETTINGS and G.SETTINGS.GAMESPEED), info and info.size / 1024 or 0)
  local game_ms = p.t_game * 1000 / p.frames
  -- Lua memory past the limit: what holds it (playtest 0.7.0: the gamepad window grew to
  -- 300 MB in 2 hours, the host stayed under 90 MB, then the gamepad window dropped to
  -- ~5 fps until it went to the menu and continued). At most every 20 minutes.
  local mem_mb = collectgarbage('count') / 1024
  if mem_mb > (D.args.census_mb or 200) and now - (D.census_t or -1e9) > 1200 then
    D.census_t = now
    local ok, err = pcall(D.heap_census)
    if not ok then D.log('ERR census %s', tostring(err)) end
  end
  p.frames, p.worst, p.t_game, p.t_draw, p.t_mod, p.t_modd, p.t0 = 0, 0, 0, 0, 0, 0, now
  -- slow game update: sample where the time goes for 5 s (LuaJIT profiler), at most
  -- every 5 minutes, and log the busiest stacks
  if (game_ms > 6 or D.args.profile) and now - (p.prof_t or -1e9) > 300 then
    p.prof_t = now
    D.profile_start(5)
  end
end

-- Sampling profiler. The game's LuaJIT has no jit.profile, so: JIT off for the sample
-- (count hooks only fire in the interpreter), a count hook every 1000 VM instructions
-- records the 4 innermost Lua frames as "file:line". Proportions, not exact times.
function D.profile_start(secs)
  if D.prof_stop then return end
  local stacks, leaves, total = {}, {}, 0
  local getinfo = debug.getinfo
  local function hook()
    local parts = {}
    for lv = 2, 5 do
      local info = getinfo(lv, 'Sl')
      if not info then break end
      -- leaf: the line; callers: the function (where it is defined)
      parts[#parts + 1] = (info.short_src or '?') .. ':' .. tostring(lv == 2 and info.currentline or info.linedefined)
    end
    local st = table.concat(parts, '|')
    stacks[st] = (stacks[st] or 0) + 1
    local fn = getinfo(2, 'S')
    local key = fn and ((fn.short_src or '?') .. ':' .. tostring(fn.linedefined)) or '?'
    leaves[key] = (leaves[key] or 0) + 1
    total = total + 1
  end
  pcall(function() jit.off() end)
  debug.sethook(hook, '', 1000)
  D.log('PROF start %ds', secs)
  D.prof_stop = {t = clock() + secs, stacks = stacks, leaves = leaves, total = function() return total end}
end

function D.profile_update()
  local ps = D.prof_stop
  if not ps or clock() < ps.t then return end
  D.prof_stop = nil
  debug.sethook()
  pcall(function() jit.on() end)
  local total = ps.total()
  local function top(t, k)
    local list = {}
    for key, c in pairs(t) do list[#list + 1] = {key, c} end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    for i = 1, math.min(k, #list) do
      D.log('PROF %s %d %.0f%% %s', t == ps.leaves and 'func' or 'stack', list[i][2], 100 * list[i][2] / math.max(1, total), list[i][1])
    end
  end
  D.log('PROF done samples=%d', total)
  top(ps.leaves, 15)
  top(ps.stacks, 15)
end

-- Native deck action. Keep it outside the spectator copy and modal screens.
function D.canWatchDeck()
  if not (G and G.STATES and G.deck and not G.deck.REMOVED and D.coop() and D.cfg.view~='off') then return false end
  if D.view or G.OVERLAY_MENU or G.screenwipe or D.usingCard() or not G.STATE_COMPLETE then return false end
  local s,S=G.STATE,G.STATES
  return (s==S.SELECTING_HAND or s==S.SHOP or s==S.BLIND_SELECT or D.is_pack_state(s)) and #D.others()>0
end
G.FUNCS.duo_watch_deck=function(e)
  if D.canWatchDeck() then D.view_next() end
end
function D.deckWatchUI()
  local box=D.watchBox
  local show=D.canWatchDeck()
  if box and (box.REMOVED or not show or D.watchMajor~=G.deck) then
    D.watchBox,D.watchMajor=nil,nil
    if not box.REMOVED then box:remove() end
  end
  if not show or D.watchBox then return end
  D.watchBox=D.makeDeckButton(G.deck,false)
  D.watchMajor=G.deck
end
G.FUNCS.duo_go_home=function()
  if D.view and not G.OVERLAY_MENU then D.view_close() end
end
function D.makeDeckButton(major,back)
  local U,C=G.UIT,G.C
  local colour=back and C.BLUE or C.PURPLE
  local action=back and 'duo_go_home' or 'duo_watch_deck'
  local def={n=U.ROOT,config={align='cm',colour=C.CLEAR,padding=0},nodes={
    {n=U.R,config={align='cm',colour=colour,minw=2.36,minh=0.60,padding=0.075,r=0.115,
      shadow=true,emboss=0.07,hover=true,button=action,id=action},nodes={
      {n=U.C,config={align='cm',padding=0.035,minw=1.55},nodes={
        {n=U.T,config={text=back and DUO_T('My table') or DUO_T('View table'),scale=0.32,colour=C.WHITE,shadow=true}}}},
      {n=U.C,config={align='cm',colour=darken(colour,0.5),r=0.065,padding=0.055,minw=0.55},nodes={
        {n=U.T,config={text=back and 'ESC' or 'TAB',scale=0.22,colour=C.WHITE,shadow=true}}}}
    }}
  }}
  return UIBox{definition=def,config={align='tm',offset={x=0.38,y=-0.72},major=major,bond='Strong'}}
end
local orig_update = love.update
function love.update(dt)
  local t0 = clock()
  orig_update(dt)
  local t1 = clock()
  D.perf.t_game = D.perf.t_game + (t1 - t0)
  local ok, err = pcall(D.update, dt)
  if not D.watchUIFailed then
    local good,reason=pcall(D.deckWatchUI)
    if not good then D.watchUIFailed=true; D.log('ERR watch button %s',tostring(reason)) end
  end
  if not ok then D.log('ERR update %s', tostring(err)) end
  D.perf.t_mod = D.perf.t_mod + (clock() - t1)
  -- test (--duo-test-smodsui): Steamodded's Mods list, then Duo's own page in it
  if D.args.test_smodsui and SMODS and D.lang_menu_ready() and not D.smodsui_done then
    D.smodsui = D.smodsui or {t = love.timer.getTime(), stage = 0}
    local su, now = D.smodsui, love.timer.getTime()
    if su.stage == 0 and now - su.t > 2 and G.FUNCS.mods_button then
      pcall(G.FUNCS.mods_button, {})
      D.log('SMODSUI list')
      su.stage, su.t = 1, now
    elseif su.stage == 1 and now - su.t > 3 and G.FUNCS.openModUI_BalatroCoop then
      pcall(G.FUNCS.openModUI_BalatroCoop, {config = {}})
      D.log('SMODSUI duo')
      su.stage, su.t = 2, now
    elseif su.stage == 2 and now - su.t > 4 then
      D.smodsui_done = true
      D.log('SMODSUI done')
      love.event.quit()
    end
  end
  if D.args.test_lang then
    local ok3, err3 = pcall(D.lang_test)
    if not ok3 then D.log('ERR langtest %s', tostring(err3)) end
  end
  if D.args.bot then
    local ok2, err2 = pcall(D.bot_update, dt)
    if not ok2 then D.log('ERR bot %s', tostring(err2)) end
  end
end

local orig_draw = love.draw
function love.draw()
  local t0 = clock()
  orig_draw()
  local t1 = clock()
  pcall(D.draw)
  D.perf.t_draw = D.perf.t_draw + (t1 - t0)
  D.perf.t_modd = D.perf.t_modd + (clock() - t1)
end

D.reset_run_state()


-- Duo 11
do
 local function setup11()
 local V={last={},hands={'Flush Five','Flush House','Five of a Kind','Straight Flush','Four of a Kind','Full House','Flush','Straight','Three of a Kind','Two Pair','Pair','High Card'}}
 D.v11=V
 local COL_NAMES={'Default','Blue','Red','Green','Purple','Gold'}
 local function colourNames()
   local t={}
   for i,k in ipairs(COL_NAMES) do t[i]=DUO_T(k) end
   return t
 end
 local function colPalette()
   return {nil,G.C.BLUE,G.C.RED,G.C.GREEN,G.C.PURPLE,G.C.GOLD}
 end
 local function baseSlotColor(slot)
   V.baseCols=V.baseCols or {}
   if not V.baseCols[slot] and D.PLAYER_COLOURS and D.PLAYER_COLOURS[slot] then
     local c=D.PLAYER_COLOURS[slot]
     V.baseCols[slot]={c[1],c[2],c[3],c[4] or 1}
   end
   return V.baseCols[slot]
 end
 -- Colors are assigned in player order: if two match, the second falls back to its default
 -- color or the first free one. Both computers work out the same result.
 local function applyColor(slot,idx)
   slot=tonumber(slot)
   if not slot or not D.PLAYER_COLOURS then return end
   V.colIdx=V.colIdx or {}
   V.colIdx[slot]=math.floor(tonumber(idx) or 0)
   local pal,used,own=colPalette(),{},true
   local function free(c)
     if not c then return false end
     for _,u in ipairs(used) do
       if math.abs(c[1]-u[1])+math.abs(c[2]-u[2])+math.abs(c[3]-u[3])<.2 then return false end
     end
     return true
   end
   for s=1,#D.PLAYER_COLOURS do
     local base,i=baseSlotColor(s),V.colIdx[s] or 0
     local want=i>=1 and i<=5 and pal[i+1] or base
     local c=want
     if not free(c) then c=base end
     for k=2,6 do if not free(c) then c=pal[k] end end
     if s==slot and c~=want then own=false end
     D.PLAYER_COLOURS[s]={c[1],c[2],c[3],c[4] or 1}
     used[s]=c
   end
   return own
 end
 local now=love.timer.getTime
 local function nick(n)
   local s=tostring(n or '')
   local out,count={},0
   for ch in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
     local ok=false
     if #ch==1 then ok=ch:match('^[%w%-_]$')~=nil
     else
       ok=ch=='á' or ch=='é' or ch=='í' or ch=='ó' or ch=='ú' or ch=='ü' or ch=='ñ'
         or ch=='Á' or ch=='É' or ch=='Í' or ch=='Ó' or ch=='Ú' or ch=='Ü' or ch=='Ñ'
     end
     if ok then
       count=count+1
       if count>10 then break end
       out[count]=ch
     end
   end
   return table.concat(out)
 end
 -- The game's text field works byte by byte: accents or ñ crash it
 local PLAIN={['á']='a',['é']='e',['í']='i',['ó']='o',['ú']='u',['ü']='u',['ñ']='n',
   ['Á']='A',['É']='E',['Í']='I',['Ó']='O',['Ú']='U',['Ü']='U',['Ñ']='N'}
 local function plainNick(n)
   return (nick(n):gsub('[\194-\244][\128-\191]*',function(ch)return PLAIN[ch] or '' end))
 end
 local function name(p)
   local n=nick(p and p.nick or (not p and D.cfg.nick11 or ''))
   return n~='' and n or (p and (DUO_T('P')..tostring(p.slot)) or DUO_T('You'))
 end
 V.name=name
 local function valid(n)
   n=tonumber(n)
   return n and n>=0 and n<math.huge and n or 0
 end
 local function hand(k)
   for i,v in ipairs(V.hands) do if k==v then return i end end
   return 0
 end
 local function hn(i)
   local k=V.hands[tonumber(i) or 0]
   return k and localize(k,'poker_hands') or '-'
 end
 local function stats()
   local d=G.GAME.duo
   d.stats11=d.stats11 or {points=0,best=0,spent=0,bought=0,saved=0}
   return d.stats11
 end
 local function pushFeed(who,txt)
   V.feed=V.feed or {me={},peer={}}
   local list=who=='me' and V.feed.me or V.feed.peer
   table.insert(list,1,txt)
   while #list>5 do table.remove(list) end
 end
 function V.scored(amt)
   local s=stats()
   s.points=s.points+amt
   s.last=hand(G.GAME.last_hand_played)
   s.value=amt
   if amt>s.best or not s.high then s.best=amt;s.high=s.last end
   pushFeed('me',hn(s.last)..'  +'..number_format(amt))
 end
 -- Money spent: only what is actually paid (cards, packs, vouchers, and shop or boss rerolls).
 -- Losing money to a blind, a rental or a card does not count as spending.
 local function paid(n)
   n=tonumber(n) or 0
   if n>0 and D.role and in_run() and G.GAME.duo and not D.building_copy then
     local s=stats();s.spent=s.spent+n
   end
 end
 -- The game records every shop payment here, right when it is charged
 local origCareer=inc_career_stat
 function inc_career_stat(stat,mod,...)
   if stat=='c_shop_dollars_spent' then paid(mod) end
   return origCareer(stat,mod,...)
 end
 -- The boss reroll is charged without being recorded: count it as it goes through ease_dollars
 local bossReroll=false
 function V.spent(mod)
   if bossReroll and not D.bank_from_peer and mod<0 then paid(-mod) end
 end
 if G.FUNCS.reroll_boss then
   local origBoss=G.FUNCS.reroll_boss
   G.FUNCS.reroll_boss=function(...)
     bossReroll=true
     local ok,r=pcall(origBoss,...)
     bossReroll=false
     if not ok then error(r,0) end
     return r
   end
 end
 local buy=G.FUNCS.buy_from_shop
 G.FUNCS.buy_from_shop=function(e,...)
   local c=e and e.config and e.config.ref_table
   local set=c and c.ability and c.ability.set
   local j=set=='Joker' and c.config and c.config.center and c.config.center.key
   local ok=buy(e,...)
   if j and ok~=false and D.role and in_run() and G.GAME.duo then
     local s=stats()
     s.bought=s.bought+1
     pushFeed('me','+ '..localize{type='name_text',set='Joker',key=j})
     if D.coop() and D.cfg.view~='off' then D.send({t='buy11',id=D.run_id(),j=j}) end
   end
   return ok
 end
 -- The game redeems vouchers with use_card -> Card:redeem, not buy_from_shop
 if Card and Card.redeem then
   local origRedeem=Card.redeem
   function Card:redeem(...)
     local set=self and self.ability and self.ability.set
     local j=set=='Voucher' and self.config and self.config.center and self.config.center.key
     local ok=origRedeem(self,...)
     if j and D.role and in_run() and G.GAME.duo and not D.building_copy then
       pushFeed('me',DUO_T('Voucher: ')..localize{type='name_text',set='Voucher',key=j})
       if D.coop() and D.cfg.view~='off' then D.send({t='vouch11',id=D.run_id(),j=j}) end
     end
     return ok
   end
 end
 if Card and Card.sell_card then
   local origSell=Card.sell_card
   function Card:sell_card(...)
     local set=self and self.ability and self.ability.set
     local j=set=='Joker' and self.config and self.config.center and self.config.center.key
     local ok=origSell(self,...)
     if j and D.role and in_run() and G.GAME.duo then
       pushFeed('me','- '..localize{type='name_text',set='Joker',key=j})
       if D.coop() and D.cfg.view~='off' then D.send({t='sell11',id=D.run_id(),j=j}) end
     end
     return ok
   end
 end
 -- The target is shared: if someone disables a boss whose ability is the target itself (The Wall,
 -- Violet Vessel), it drops for the others too. Other abilities still belong to each table.
 local GOAL_BOSS={['The Wall']=true,['Violet Vessel']=true}
 local origDisable=Blind.disable
 function Blind:disable(...)
   if not D.role or not in_run() or G.GAME.blind~=self then return origDisable(self,...) end
   if GOAL_BOSS[self.name] then
     if self.disabled then return end
     D.R(G.GAME.round).goalOff=true
   end
   -- The game would end the round at once if the target is already met: in co-op the mod ends it,
   -- once everyone has played their hand
   local em=G.E_MANAGER
   local own=rawget(em,'add_event')
   local add=em.add_event
   em.add_event=function(m,ev,...)
     local f=type(ev)=='table' and ev.func
     if type(f)=='function' then
       ev.func=function(...)
         local st,done=G.STATE,G.STATE_COMPLETE
         local a,b=f(...)
         if D.coop() and G.STATE==G.STATES.NEW_ROUND and st~=G.STATE then G.STATE,G.STATE_COMPLETE=st,done end
         return a,b
       end
     end
     return add(m,ev,...)
   end
   local ok,err=pcall(origDisable,self,...)
   em.add_event=own
   if not ok then error(err,0) end
 end
 -- What the others are told: also after continuing or recovering the run
 function V.goalOff(r)
   local b=G.GAME.blind
   if b and b.disabled and GOAL_BOSS[b.name] and G.GAME.facing_blind then r.goalOff=true end
   return r.goalOff and 1 or 0
 end
 function V.goalApply(r)
   local b,s=G.GAME.blind,G.STATE
   if not r.goalOff or r.ended or r.reported or D.own_easing or not G.GAME.facing_blind then return end
   if not b or b.disabled or not GOAL_BOSS[b.name] or s~=G.STATES.SELECTING_HAND and s~=G.STATES.DRAW_TO_HAND then return end
   b:disable()
   r.target=b.chips
   D.log('V11 goal off r=%d chips=%s',G.GAME.round,tostring(b.chips))
   D.toast(DUO_T('Boss disabled: target drops to ')..number_format(b.chips))
 end
 function V.finish(r)
   local s=stats()
   if r.credited11 then return end
   r.credited11=true
   if r.endTotal>=r.endGoal and r.endTotal-r.mine<r.endGoal then s.saved=s.saved+1 end
 end
 local function report()
   if not D.coop() or not D.run_id() then return end
   local g=G.GAME
   local s=stats()
   local levels,most,max={},0,0
   for i,k in ipairs(V.hands) do
     local h=g.hands[k]
     local visible=h and (h.visible or (h.played or 0)>0)
     levels[i]=visible and D.cfg.view~='off' and h.level or 0
     if visible and (h.played or 0)>max then most,max=i,h.played end
   end
   local cr=g.current_round
   local m={t='data11',id=D.run_id(),r=g.round,h=cr.hands_left,d=cr.discards_left,
     pts=num(s.points),best=num(s.best),spent=num(s.spent),b=s.bought,saved=s.saved,
     last=s.last or 0,value=num(s.value),high=s.high or 0,fav=most,levels=table.concat(levels,',')}
   local key=encode(m)
   if key~=V.reportKey or now()>(V.nextReport or 0) then
     D.send(m);V.reportKey=key;V.nextReport=now()+5
   end
 end
 local function root()
   return tostring(G.SETTINGS.profile)..'/duo11/'
 end
 local fs=love.filesystem
 local function loadIndex()
   if V.dir==root() then return end
   V.dir=root();V.list={}
   fs.createDirectory(V.dir)
   for k in (fs.read(V.dir..'index.txt') or ''):gmatch('[%w_%-]+') do
     if fs.getInfo(V.dir..k..'.bin') then V.list[#V.list+1]=k end
   end
 end
 function V.backup(m,z,p)
   local save=G.ARGS.save_run
   if not save or not save.GAME or not save.GAME.duo or save.GAME.duo.id~=m.id or save.GAME.round~=m.r or save.STATE~=G.STATE then return end
   loadIndex()
   local a,b=m.n,z.n or 0
   if D.role=='guest' then a,b=b,a end
   local key=table.concat({m.id,m.r,m.a,m.o or 'x',m.ph,a,b},'_')
   if not key:match('^[%w_]+$') then return end
   local path=V.dir..key..'.bin'
   local raw=love.data.compress('string','zlib',STR_PACK({save=save,peer=p.uid,key=key}))
   assert(fs.write(path,raw))
   assert(fs.read(path)==raw)
   local nextList,drop={key},{}
   for _,old in ipairs(V.list) do
     if old~=key then
       if #nextList<3 and old:match('^%w+_%d+_')~=key:match('^%w+_%d+_') then nextList[#nextList+1]=old
       else drop[#drop+1]=old end
     end
   end
   assert(fs.write(V.dir..'index.txt',table.concat(nextList,'\n')))
   V.list=nextList
   for _,old in ipairs(drop) do fs.remove(V.dir..old..'.bin') end
   V.nextHello=0
   D.log('V11 backup %s',key)
 end
 local function readSave(key,p)
   for _,k in ipairs(V.list or {}) do
     if k==key then
       local ok,t=pcall(function()return STR_UNPACK(love.data.decompress('string','zlib',assert(fs.read(V.dir..k..'.bin'))))end)
       if ok and t and t.key==key and t.peer==p.uid and t.save and t.save.GAME and t.save.GAME.duo then return t.save end
     end
   end
 end
 local function common()
   if in_run() or not D.active or not D.two_players() then return end
   loadIndex()
   local p=D.others()[1]
   if not p or p.version~=D.VERSION or p.phase~='menu' then return end
   for _,key in ipairs(V.list) do
     if p.keys11 and p.keys11[key] then return key,p end
   end
 end
 local function restore(key,p)
   if key~=common() or G.screenwipe then return end
   local save=readSave(key,p)
   if not save then D.toast(DUO_T('Backup not available'));return end
   V.vote=nil;p.vote11=nil
   if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
   D.net_action=true
   local ok,err=pcall(G.FUNCS.start_run,nil,{savetext=save})
   D.net_action=false
   D.log('V11 restore %s ok=%s %s',key,tostring(ok),tostring(err))
 end
 local function syncMenu()
   if not G.SETTINGS or not G.SETTINGS.profile or not D.active then V.vote=nil;return end
   if now()>=(V.nextHello or 0) then
     loadIndex()
     D.send({t='hello11',nick=nick(D.cfg.nick11)~='' and nick(D.cfg.nick11) or '.',col=tostring(tonumber(D.cfg.col11) or 0),keys=not in_run() and table.concat(V.list,',') or '-'})
     V.nextHello=now()+4
   end
   if not V.vote then return end
   local k,p=common()
   if not k or k~=V.vote or now()>V.deadline or not G.OVERLAY_MENU or G.OVERLAY_MENU~=V.dialog then
     V.vote=nil;D.send({t='vote11',k='-'});return
   end
   if D.role=='host' and p.vote11==k and now()<p.until11 and not G.screenwipe then
     D.send({t='load11',k=k});restore(k,p)
   end
 end
 G.FUNCS.v11Recover=function()
   local k,p=common()
   if not k or not readSave(k,p) then D.toast(DUO_T('No shared backup available'));return end
   V.vote=k;V.deadline=now()+30;V.dialog=G.OVERLAY_MENU
   D.send({t='vote11',k=k})
 end
 local function notice(p,jkey,kind)
   kind=kind or 'buy'
   local set=kind=='vouch' and 'Voucher' or 'Joker'
   local labelTxt=kind=='sell' and DUO_T('−  Sold') or (kind=='vouch' and DUO_T('+  Voucher') or DUO_T('+  Joker'))
   V.news={key=jkey,set=set,kind=kind,labelTxt=labelTxt,name=name(p),jname=localize{type='name_text',set=set,key=jkey},slot=p.slot,at=now()}
   V.newsEnd=now()+3.2
 end
 local function sfx(code,pitch,vol)
   if play_sound then pcall(play_sound,code,pitch,vol) end
 end
 -- Positions are measured on the game table, not the window: that way they land on the
 -- same card even if each player has a different screen size
 local function fmtN(v)
   return string.format('%.4f',v)
 end
 local function tablePos(v)
   v=tonumber(v)
   if v and v==v then return math.max(-1,math.min(2,v)) end
 end
 local function room()
   local o=G.ROOM_ORIG or G.ROOM and G.ROOM.T or {x=0,y=0}
   return o.x,o.y,G.TILESIZE*G.TILESCALE
 end
 local function normMouse(px,py)
   local mx,my=px,py
   if not mx or not my then
     local c=G.CONTROLLER
     if c and c.HID and c.HID.controller and c.cursor_position then mx,my=c.cursor_position.x,c.cursor_position.y
     else mx,my=love.mouse.getPosition() end
   end
   local ox,oy,u=room()
   return tablePos((mx/u-ox)/G.TILE_W) or .5,tablePos((my/u-oy)/G.TILE_H) or .5
 end
 local function toScreen(x,y,sw,sh)
   local ox,oy,u=room()
   return math.max(0,math.min(sw-1,(x*G.TILE_W+ox)*u)),math.max(0,math.min(sh-1,(y*G.TILE_H+oy)*u))
 end
 V.cursors={};V.cursorDraw={};V.quads={}
 local function jokerQuad(jkey,set)
   local center=G.P_CENTERS and G.P_CENTERS[jkey]
   if not center or not G.ASSET_ATLAS then return nil end
   local defaultAtlas=set=='Voucher' and 'Voucher' or 'Joker'
   local atlas=G.ASSET_ATLAS[center.atlas or defaultAtlas] or G.ASSET_ATLAS[defaultAtlas] or G.ASSET_ATLAS.Joker
   if not atlas or not atlas.image or not atlas.px or not atlas.py then return nil end
   local pos=center.pos or {x=0,y=0}
   local cacheKey=tostring(set or 'Joker')..':'..jkey..':'..tostring(pos.x)..','..tostring(pos.y)
   local entry=V.quads[cacheKey]
   if entry then return entry end
   local iw,ih=atlas.image:getDimensions()
   local q=love.graphics.newQuad(pos.x*atlas.px,pos.y*atlas.py,atlas.px,atlas.py,iw,ih)
   local sq
   if center.soul_pos then
     sq=love.graphics.newQuad(center.soul_pos.x*atlas.px,center.soul_pos.y*atlas.py,atlas.px,atlas.py,iw,ih)
   end
   entry={img=atlas.image,quad=q,soul=sq,px=atlas.px,py=atlas.py}
   V.quads[cacheKey]=entry
   return entry
 end
 local rx=D.handle
 D.handle=function(m,line)
   local p=D.peers[m.f]
   if m.t=='hi' or m.t=='rs' then V.nextHello=0;V.reportKey=nil;V.vote=nil;V.cursors={} end
   if not (p and p.on and m.f~=D.uid) then return rx(m,line) end
   if m.t=='hello11' then
     p.nick=nick(m.nick);p.keys11={}
     if m.col~=nil and p.slot then applyColor(p.slot,m.col) end
     for k in (m.keys or ''):gmatch('[%w_]+') do p.keys11[k]=true end
     return
   elseif m.t=='vote11' then
     p.vote11=m.k;p.until11=now()+30
     if m.k~='-' then D.toast(name(p)..DUO_T(' wants to recover the run')) end
     return
   elseif m.t=='load11' then
     if D.role=='guest' and p.slot==1 and V.vote and V.vote==m.k and now()<V.deadline and G.OVERLAY_MENU==V.dialog then restore(m.k,p) end
     return
   elseif m.t=='menu11' then
     if D.role=='guest' and p.slot==1 and in_run() and (not m.id or m.id==D.run_id()) and not V.leavingMenu then
       V.leavingMenu=true
       D.toast(DUO_T('The host went back to the main menu'))
       if D.view and D.view_close then pcall(D.view_close) end
       if G.OVERLAY_MENU and G.FUNCS.exit_overlay_menu then pcall(G.FUNCS.exit_overlay_menu) end
       if G.FUNCS.go_to_menu then pcall(G.FUNCS.go_to_menu) end
     end
     return
   elseif m.t=='data11' then
     m.lv={}
     for v in (m.levels or ''):gmatch('%d+') do if #m.lv>=12 then break end;m.lv[#m.lv+1]=valid(v) end
     local prev=p.data11
     p.data11=m
     if valid(m.last)>0 and valid(m.value)>0 and (not prev or prev.value~=m.value or prev.last~=m.last or prev.r~=m.r) then
       pushFeed('peer',hn(m.last)..'  +'..number_format(valid(m.value)))
     end
     return
   elseif m.t=='cur11' then
     -- with three players, the others' cursors arrive too
     if m.to and m.to~=D.uid then return end
     if not D.coop() or not m.id or m.id~=D.run_id() then return end
     -- own: the one playing, as seen by their watcher. Without own: the watcher, as seen by the one playing
     local own=m.own=='1'
     local shown=own and D.view and D.view.P==p or not own and D.watchers[p.uid]
     if m.off or D.cfg.view=='off' or not shown then
       V.cursors[p.uid]=nil;V.cursorDraw[p.uid]=nil
     else
       local cx,cy=tablePos(m.x),tablePos(m.y)
       local old=V.cursors[p.uid]
       if old and old.own~=own then V.cursorDraw[p.uid]=nil end
       if cx and cy then V.cursors[p.uid]={p=p,x=cx,y=cy,at=now(),own=own} end
     end
     return
   elseif m.t=='buy11' or m.t=='sell11' or m.t=='vouch11' or m.t=='mark11' then
     if not D.coop() or not m.id or m.id~=D.run_id() then return end
     if m.t=='buy11' and D.cfg.view~='off' and G.P_CENTERS[m.j] and G.P_CENTERS[m.j].set=='Joker' then
       notice(p,m.j,'buy')
       pushFeed('peer','+ '..localize{type='name_text',set='Joker',key=m.j})
       sfx('coin5',1.02,0.34)
     elseif m.t=='sell11' and D.cfg.view~='off' and G.P_CENTERS[m.j] and G.P_CENTERS[m.j].set=='Joker' then
       notice(p,m.j,'sell')
       pushFeed('peer','- '..localize{type='name_text',set='Joker',key=m.j})
       sfx('cardSlide1',0.85,0.28)
     elseif m.t=='vouch11' and D.cfg.view~='off' and G.P_CENTERS[m.j] and G.P_CENTERS[m.j].set=='Voucher' then
       notice(p,m.j,'vouch')
       pushFeed('peer',DUO_T('Voucher: ')..localize{type='name_text',set='Voucher',key=m.j})
       sfx('coin5',1.12,0.30)
     elseif m.t=='mark11' and (not m.to or m.to==D.uid) and D.watchers[p.uid] and D.cfg.view~='off' and (not m.r or tonumber(m.r)==G.GAME.round) then
       local mxn,myn=tablePos(m.x),tablePos(m.y)
       local cid=tonumber(m.c)
       if cid or (mxn and myn) then
         V.mark={id=cid,x=mxn,y=myn,at=now(),p=p,slot=p.slot}
         sfx('chips1',0.70,0.34)
       end
     end
     return
   end
   return rx(m,line)
 end
 function V.data(p)
   if p and p.data11 and p.data11.id==D.run_id() then return p.data11 end
 end

 local function page(nodes,back)
   G.SETTINGS.paused=true
   G.FUNCS.overlay_menu{definition=create_UIBox_generic_options{contents=nodes,back_func=back}}
   -- the text field leaves part of the menu misplaced until it is recalculated
   local box=G.OVERLAY_MENU
   if type(box)=='table' and box.recalculate then box:recalculate() end
 end
 local function btn(k,t,c)
   return vrow({UIBox_button{button=k,label={t},minw=6.4,minh=.64,scale=.38,colour=c or G.C.PURPLE}},.046)
 end
 local SOFT={.78,.84,.88,1}
 local function title(t)return menu_text(t,.54,G.C.GOLD)end
 -- Steam names can have any symbol: keep the letters the game's font can draw
 local function friendName(s)
   local out,n={},0
   for ch in tostring(s or ''):gmatch('[%z\1-\127\194-\244][\128-\191]*') do
     local b=ch:byte()
     if (#ch==1 and b>=32 and b<127 or #ch==2 and b>=195 and b<=197) and n<16 then out[#out+1]=ch;n=n+1 end
   end
   local r=table.concat(out):gsub('^%s+',''):gsub('%s+$','')
   return r~='' and r or DUO_T('a friend')
 end
 G.FUNCS.duo_menu=function()
   D.join_edit=nil
   local nodes={title(DUO_T('Co-op'))}
   local function add(x) nodes[#nodes+1]=x end
   if D.role then
     local p=D.others()[1]
     add(menu_text((D.role=='host' and DUO_T('Host') or DUO_T('Guest'))..'   /   '..(p and name(p) or DUO_T('Waiting for connection')),.37))
     local st=D.steam11
     if st and st.on then
       if st.on=='host' then
         V.steamCode={text=st.room and (DUO_T('Code   ')..st.room) or DUO_T('Creating Steam room...')}
         add(vrow({{n=G.UIT.T,config={ref_table=V.steamCode,ref_value='text',scale=.42,colour=G.C.GOLD,shadow=true}}}))
         add(btn('v11Invite',DUO_T('Invite friends'),G.C.GREEN))
         add(btn('v11CopyCode',DUO_T('Copy code'),G.C.ORANGE))
       else add(menu_text(DUO_T('Connected over Steam'),.31,SOFT)) end
     elseif D.role=='host' then
       local addrs=D.my_addresses()
       local ip=table.concat(addrs,'   ')
       if ip~='' then
         add(menu_text(ip,.31))
         add(btn('v11CopyIP',DUO_T('Copy IP'),G.C.ORANGE))
       end
     end
     if D.active and not in_run() and D.two_players() then
       add(btn('v11Copies',DUO_T('Recover run'),G.C.GREEN))
     end
   else
     local i=D.steam11 and D.steam11.invited
     if i and not in_run() then add(btn('v11InviteJoin',DUO_T('Join ')..friendName(i.name),G.C.GREEN)) end
     add(btn('duo_two_windows',DUO_T('Play on this PC'),G.C.BLUE))
     add(btn('v11Steam',DUO_T('Play over Steam'),G.C.GREEN))
     add(btn('duo_host',DUO_T('Create room by IP'),G.C.ORANGE))
     add(btn('duo_join_menu',DUO_T('Join by IP'),G.C.ORANGE))
   end
   add(btn('v11Profile',DUO_T('Nickname and controls'),G.C.BLUE))
   if in_run() and D.coop() then add(btn('v11Feed',DUO_T('Recent plays'),G.C.ORANGE)) end
   add(btn('v11History',DUO_T('Co-op history'),G.C.GREY))
   add(btn('duo_shared_menu',DUO_T('Rules')))
   add(btn('duo_share_menu',DUO_T('Table and spectator')))
   if not in_run() then
     local ready=D.update11 and D.update11.state=='ready'
     add(btn(ready and 'v11Restart' or 'v11Update',ready and DUO_T('Restart to use ')..D.update11.version or DUO_T('Updates'),ready and G.C.GREEN or G.C.GREY))
   end
   if D.role~='guest' then add(btn('v11Windows',DUO_T('Windows and connection'),G.C.GREY)) end
   if D.role then add(btn('duo_off',DUO_T('Disconnect'),G.C.RED)) end
   page(nodes)
 end
 local function histPath() return root()..'history.txt' end
 local function loadHistory()
   local out={}
   local raw=fs.read(histPath()) or ''
   for line in raw:gmatch('[^\r\n]+') do
     local w,ante,rd,tot,mine,theirs,pname,seed,day=line:match('^([01])|(%d+)|(%d+)|([^|]+)|([^|]+)|([^|]+)|([^|]*)|([^|]*)|?([%d/]*)$')
     if w then
       out[#out+1]={win=w=='1',ante=tonumber(ante) or 1,round=tonumber(rd) or 1,total=tonumber(tot) or 0,mine=tonumber(mine) or 0,theirs=tonumber(theirs) or 0,partner=pname~='' and pname or DUO_T('Partner'),seed=seed or '',day=day or ''}
     end
   end
   return out
 end
 local function recordHistory(win,p)
   local s=stats()
   local m=V.data(p) or {}
   local mine,theirs=valid(s.points),valid(m.pts)
   local total=mine+theirs
   local ante=G.GAME.round_resets and G.GAME.round_resets.ante or 1
   local rd=G.GAME.round or 1
   local pname=p and name(p) or DUO_T('Partner')
   local seed=tostring(G.GAME.pseudorandom and G.GAME.pseudorandom.seed or ''):gsub('|','')
   local line=table.concat({win and '1' or '0',math.floor(ante),math.floor(rd),num(total),num(mine),num(theirs),(pname:gsub('|','')),seed,os.date('%d/%m')},'|')
   local list={line}
   local raw=fs.read(histPath()) or ''
   for old in raw:gmatch('[^\r\n]+') do
     if #list>=20 then break end
     list[#list+1]=old
   end
   fs.createDirectory(root())
   pcall(fs.write,histPath(),table.concat(list,'\n'))
 end
 local function bestDuoScore()
   local best=0
   for _,e in ipairs(loadHistory()) do if e.total>best then best=e.total end end
   return best
 end
 V.recordHistory=recordHistory
 V.loadHistory=loadHistory
 V.bestDuoScore=bestDuoScore
 G.FUNCS.v11Feed=function()
   local f=V.feed or {me={},peer={}}
   local p=D.others()[1] or V.peer
   local rows={title(DUO_T('Recent plays'))}
   rows[#rows+1]=menu_text(name(),.38,D.PLAYER_COLOURS[D.slot] or G.C.BLUE)
   if #f.me==0 then rows[#rows+1]=menu_text(DUO_T('No plays yet'),.32,SOFT)
   else for _,t in ipairs(f.me) do rows[#rows+1]=menu_text(t,.33) end end
   rows[#rows+1]=menu_text(p and name(p) or DUO_T('Partner'),.38,D.PLAYER_COLOURS[p and p.slot or (D.slot==2 and 1 or 2)] or G.C.RED)
   if #f.peer==0 then rows[#rows+1]=menu_text(DUO_T('No plays yet'),.32,SOFT)
   else for _,t in ipairs(f.peer) do rows[#rows+1]=menu_text(t,.33) end end
   page(rows,'duo_menu')
 end
 local function cell(nodes,w,align,cfg)
   cfg=cfg or {}
   cfg.align,cfg.minw=align or 'cm',w
   return {n=G.UIT.C,config=cfg,nodes=nodes}
 end
 local function line(t,scale,colour,align)
   return {n=G.UIT.R,config={align=align or 'cm',padding=.02},nodes={{n=G.UIT.T,config={text=t,scale=scale,colour=colour or G.C.WHITE,shadow=true}}}}
 end
 local function stat(label,value,colour)
   return cell({line(label,.3,SOFT),line(value,.5,colour)},3.5,'cm',{r=.1,padding=.08,colour=G.C.BLACK,emboss=.05})
 end
 local function gap(w) return {n=G.UIT.B,config={w=w or .12,h=.05}} end
 local function short(t)
   local out,n={},0
   for ch in t:gmatch('[%z\1-\127\194-\244][\128-\191]*') do n=n+1;if n>12 then out[12]='.';break end;out[n]=ch end
   return table.concat(out)
 end
 local function matchRow(e)
   local sum=e.mine+e.theirs
   local part=sum>0 and e.mine/sum or .5
   local pct=math.floor(part*100+.5)
   local W=4.6
   local mine=math.max(.12,math.min(W-.12,W*part))
   local c1,c2=G.C.BLUE,G.C.RED
   return {n=G.UIT.R,config={align='cm',padding=.05},nodes={
     {n=G.UIT.C,config={align='cm',r=.1,padding=.07,colour=G.C.BLACK,emboss=.05},nodes={
       cell({line(e.win and DUO_T('Win') or DUO_T('Loss'),.36)},1.75,'cm',{r=.1,minh=.72,colour=e.win and G.C.GREEN or G.C.RED}),
       gap(),
       cell({line(DUO_T('Ante ')..math.floor(e.ante),.34),line(DUO_T('Round ')..math.floor(e.round)..(e.day~='' and '  -  '..e.day or ''),.27,SOFT)},2.1),
       cell({line(number_format(e.total),.44,G.C.GOLD),line(DUO_T('points'),.25,SOFT)},2.6),
       gap(),
       cell({
         {n=G.UIT.R,config={align='cm'},nodes={
           cell({line(short(name())..'  '..(sum>0 and pct or 0)..' %',.29,G.C.WHITE,'cl')},W/2,'cl'),
           cell({line((sum>0 and 100-pct or 0)..' %  '..short(e.partner),.29,G.C.WHITE,'cr')},W/2,'cr')}},
         {n=G.UIT.R,config={align='cm',padding=.03},nodes={
           {n=G.UIT.C,config={align='cm',minw=mine,minh=.17,colour=c1},nodes={}},
           {n=G.UIT.C,config={align='cm',minw=W-mine,minh=.17,colour=c2},nodes={}}}}},W)
     }}}}
 end
 local PER=5
 G.FUNCS.v11History=function()
   local list=loadHistory()
   local rows={title(DUO_T('Co-op history'))}
   if #list==0 then
     rows[#rows+1]=menu_text(DUO_T('No finished runs yet'),.38)
     rows[#rows+1]=menu_text(DUO_T('Win or lose, your finished runs show up here'),.31,SOFT)
     page(rows,'duo_menu');return
   end
   local wins,best=0,0
   for _,e in ipairs(list) do if e.win then wins=wins+1 end;best=math.max(best,e.total) end
   rows[#rows+1]={n=G.UIT.R,config={align='cm',padding=.06},nodes={
     stat(DUO_T('Runs'),tostring(#list)),gap(),
     stat(DUO_T('Wins'),wins..'  ('..math.floor(wins/#list*100+.5)..' %)',G.C.GREEN),gap(),
     stat(DUO_T('Record'),number_format(best),G.C.GOLD)}}
   local pages=math.ceil(#list/PER)
   V.hpage=math.max(1,math.min(pages,V.hpage or 1))
   for i=(V.hpage-1)*PER+1,math.min(#list,V.hpage*PER) do rows[#rows+1]=matchRow(list[i]) end
   if pages>1 then
     rows[#rows+1]={n=G.UIT.R,config={align='cm',padding=.05},nodes={
       UIBox_button{button='v11HistPrev',label={'<'},minw=.9,minh=.55,scale=.4,colour=V.hpage>1 and G.C.ORANGE or G.C.GREY,col=true},
       cell({line(DUO_T('Page ')..V.hpage..DUO_T(' of ')..pages,.34)},3.2),
       UIBox_button{button='v11HistNext',label={'>'},minw=.9,minh=.55,scale=.4,colour=V.hpage<pages and G.C.ORANGE or G.C.GREY,col=true}}}
   end
   page(rows,'duo_menu')
 end
 G.FUNCS.v11HistPrev=function() V.hpage=(V.hpage or 1)-1;G.FUNCS.v11History() end
 G.FUNCS.v11HistNext=function() V.hpage=(V.hpage or 1)+1;G.FUNCS.v11History() end
 G.FUNCS.v11DeckMode=function()
   if not (D.view and D.view.deck) then return end
   D.view.deckFull=not D.view.deckFull
   D.view_show()
 end
 -- Updates
 G.FUNCS.v11Update=function()
   local u=D.update11
   V.updText={text=u.text()}
   local rows={title(DUO_T('Updates')),menu_text(DUO_T('Installed version: ')..D.VERSION,.38),
     vrow({{n=G.UIT.T,config={ref_table=V.updText,ref_value='text',scale=.34,colour=G.C.GOLD,shadow=true}}},.1)}
   if u.state=='ready' then
     rows[#rows+1]=btn('v11Restart',DUO_T('Restart now'),G.C.GREEN)
   else
     rows[#rows+1]=btn('v11CheckUpdate',DUO_T('Check now'),G.C.GREEN)
   end
   rows[#rows+1]=create_option_cycle{label=DUO_T('Update when the game starts'),options={DUO_T('Automatic'),DUO_T('Don\'t check')},scale=.75,w=5,current_option=D.cfg.upd11=='off' and 2 or 1,opt_callback='v11SetUpdate'}
   rows[#rows+1]=menu_text(DUO_T('Downloaded from GitHub and verified before installing'),.27,SOFT)
   page(rows,'duo_menu')
   V.updPage={box=G.OVERLAY_MENU,state=u.state}
 end
 G.FUNCS.v11CheckUpdate=function() D.update11.check(true);G.FUNCS.v11Update() end
 G.FUNCS.v11SetUpdate=function(args) D.cfg.upd11=args.to_key==2 and 'off' or 'on';D.save_cfg() end
 G.FUNCS.v11Restart=function() D.update11.restart() end
 G.FUNCS.v11Later=function() G.FUNCS.exit_overlay_menu() end
 local function updateMenu()
   local u=D.update11
   u.tick()
   if V.updText then V.updText.text=u.text() end
   local p=V.updPage
   if p then
     if G.OVERLAY_MENU~=p.box then V.updPage=nil
     elseif p.state~=u.state and u.state=='ready' then G.FUNCS.v11Update() end
   end
   if u.state=='ready' and not V.updTold and not in_run() and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not G.OVERLAY_MENU and not G.screenwipe then
     V.updTold=true
     if D.role then D.toast(DUO_T('Version ')..u.version..DUO_T(' installed. Restart to use it'))
     else
       page({title(DUO_T('Mod updated')),menu_text(DUO_T('You now have version ')..u.version..DUO_T('. Restart to use it.'),.38),
         menu_text(DUO_T('Tell your partner: you both need the same version'),.31,SOFT),
         btn('v11Restart',DUO_T('Restart now'),G.C.GREEN),btn('v11Later',DUO_T('Later'),G.C.GREY)})
     end
   end
 end
 G.FUNCS.v11Copies=function()
   local k,p=common()
   local rows={title(DUO_T('Recover run'))}
   if k and readSave(k,p) then
     local _,r,a,o,ph=k:match('^(%w+)_(%d+)_(%d+)_(%w+)_(%w+)')
     rows[#rows+1]=menu_text(DUO_T('Ante ')..a..DUO_T('   /   Round ')..r..'   /   '..(ph=='shop' and DUO_T('Shop') or ph=='blind' and DUO_T('Blind select') or DUO_T('Blind')),.42)
     rows[#rows+1]=menu_text(DUO_T('You both have to confirm within 30 seconds.'),.34)
     rows[#rows+1]=menu_text(DUO_T('Continuing will replace the current save.'),.32,G.C.GOLD)
     rows[#rows+1]=btn('v11Recover',DUO_T('Confirm recovery'),G.C.GREEN)
     V.hint={text=''}
     rows[#rows+1]=vrow({{n=G.UIT.T,config={ref_table=V.hint,ref_value='text',scale=.34,colour=G.C.GOLD}}})
   else
     rows[#rows+1]=menu_text(DUO_T('No shared backup. Both go back to the main menu.'),.35)
     rows[#rows+1]=btn('v11Copies',DUO_T('Search again'),G.C.BLUE)
   end
   page(rows,'duo_menu')
 end
 G.FUNCS.v11CopyIP=function()
   local addrs=D.my_addresses()
   local ip=addrs and addrs[1]
   if ip and love.system and love.system.setClipboardText then
     pcall(love.system.setClipboardText,ip)
     D.toast(DUO_T('IP copied: ')..ip)
   else
     D.toast(DUO_T('No IP available'))
   end
 end
 G.FUNCS.v11CopyCode=function()
   local c=D.steam11.room
   if not c then D.toast(DUO_T('The room is still being created'));return end
   pcall(love.system.setClipboardText,c)
   D.toast(DUO_T('Code copied: ')..c)
 end
 -- Invite Steam friends with a click
 local STATE={'In Balatro','Online','In another game'}
 local sentTo={}
 local function contactKey(list)
   local t={}
   for i,f in ipairs(list) do t[i]=f.id..f.state..(now()-(sentTo[f.id] or -99)<20 and 's' or '') end
   return table.concat(t,',')
 end
 G.FUNCS.v11Invite=function(e)
   local st=D.steam11
   if not st.room then D.toast(DUO_T('The room is still being created'));return end
   local list=st.drv.contacts()
   local per=6
   local pages=math.max(1,math.ceil(#list/per))
   local move=e and e.config and e.config.ref_table and e.config.ref_table.move or 0
   V.invitePage=math.max(1,math.min(pages,(V.invitePage or 1)+move))
   local rows={title(DUO_T('Invite friends')),menu_text(DUO_T('Click a name to send them a Steam invite'),.32,SOFT)}
   for i=(V.invitePage-1)*per+1,math.min(#list,V.invitePage*per) do
     local f=list[i]
     local sent=now()-(sentTo[f.id] or -99)<20
     rows[#rows+1]=vrow({UIBox_button{button='v11InviteSend',ref_table=f,label={friendName(f.name)..'   -   '..(sent and DUO_T('Invited') or DUO_T(STATE[f.state]))},
       minw=6.4,minh=.6,scale=.36,colour=sent and G.C.GREY or f.state==1 and G.C.GREEN or G.C.BLUE}},.04)
   end
   if #list==0 then rows[#rows+1]=menu_text(DUO_T('No friends online right now. They will show up here'),.31,SOFT) end
   if pages>1 then
     rows[#rows+1]=vrow({UIBox_button{button='v11Invite',ref_table={move=-1},label={'<'},minw=1,minh=.55,scale=.4,colour=G.C.RED,col=true},
       {n=G.UIT.C,config={align='cm',minw=2.4},nodes={{n=G.UIT.T,config={text=V.invitePage..' / '..pages,scale=.36,colour=G.C.WHITE}}}},
       UIBox_button{button='v11Invite',ref_table={move=1},label={'>'},minw=1,minh=.55,scale=.4,colour=G.C.RED,col=true}},.04)
   end
   rows[#rows+1]=menu_text(DUO_T('Your friend needs Balatro Coop open to accept'),.30,SOFT)
   page(rows,'duo_menu')
   V.inviteBox={box=G.OVERLAY_MENU,key=contactKey(list),at=now()+1}
 end
 G.FUNCS.v11InviteSend=function(e)
   local f=e.config.ref_table
   if now()-(sentTo[f.id] or -99)<20 then return end
   if D.steam11.drv.invite(f.id) then
     sentTo[f.id]=now()
     D.toast(DUO_T('Invite sent to ')..friendName(f.name))
   else D.toast(DUO_T('Steam couldn\'t send the invite')) end
   G.FUNCS.v11Invite()
 end
 G.FUNCS.v11InviteJoin=function() D.steam11.joinInvite() end
 function V.onInvite(i)
   local n=friendName(i.name)
   if in_run() then D.toast(n..DUO_T(' invited you. Go back to the main menu to join'));return end
   if i.accepted then return end
   if G.OVERLAY_MENU or D.role or G.STAGE~=G.STAGES.MAIN_MENU then D.toast(n..DUO_T(' invites you to play'));return end
   page({title(DUO_T('Invitation')),menu_text(n..DUO_T(' invites you to play'),.42),btn('v11InviteJoin',DUO_T('Join'),G.C.GREEN)})
   play_sound('highlight1',1.2,.6)
 end
 local function roomKey(list)
   local t={}
   for i,f in ipairs(list) do t[i]=f.id..f.code end
   return table.concat(t,',')
 end
 G.FUNCS.v11Steam=function()
   D.join_edit=nil
   local st=D.steam11
   local ok,why=st.ready()
   local rows={title(DUO_T('Play over Steam'))}
   if not ok then
     rows[2]=menu_text(why,.36,SOFT)
     page(rows,'duo_menu')
     return
   end
   local list=st.drv.friends()
   rows[#rows+1]=btn('v11SteamHost',DUO_T('Create room'),G.C.GREEN)
   rows[#rows+1]=btn('v11SteamCode',DUO_T('Join with a code'),G.C.ORANGE)
   rows[#rows+1]=menu_text(DUO_T('Your friends\' rooms'),.38,G.C.GOLD)
   for i=1,math.min(4,#list) do
     local n=plainNick(list[i].name)
     rows[#rows+1]=vrow({UIBox_button{button='v11SteamFriend',ref_table=list[i],label={DUO_T('Join ')..(n~='' and n or DUO_T('a friend'))},minw=6.4,minh=.64,scale=.38,colour=G.C.BLUE}},.046)
   end
   if #list==0 then rows[#rows+1]=menu_text(DUO_T('None open right now. They will show up here'),.31,SOFT) end
   rows[#rows+1]=menu_text(DUO_T('You both need Steam running and different accounts'),.30,SOFT)
   page(rows,'duo_menu')
   V.steamPage={box=G.OVERLAY_MENU,key=roomKey(list),at=now()+1}
 end
 G.FUNCS.v11SteamHost=function()
   if D.steam11.start_host() then G.FUNCS.duo_menu() end
 end
 G.FUNCS.v11SteamFriend=function(e)
   if D.steam11.start_guest(e.config.ref_table.code) then G.FUNCS.exit_overlay_menu() end
 end
 G.FUNCS.v11SteamCode=function()
   D.join_edit={text='',shown='_',steam=true}
   page({title(DUO_T('Room code')),menu_text(DUO_T('Type or paste the code your friend gives you'),.32),
     vrow({{n=G.UIT.C,config={align='cm',padding=.12,r=.1,minw=5,minh=.8,colour=G.C.BLACK},nodes={
       {n=G.UIT.T,config={ref_table=D.join_edit,ref_value='shown',scale=.5,colour=G.C.WHITE}}}}}),
     btn('duo_join_paste',DUO_T('Paste'),G.C.GREY),btn('duo_join_go',DUO_T('Join'),G.C.ORANGE)},'v11Steam')
 end
 local joinGo=G.FUNCS.duo_join_go
 G.FUNCS.duo_join_go=function(e)
   local je=D.join_edit
   if not (je and je.steam) then return joinGo(e) end
   if je.text~='' and D.steam11.start_guest(je.text) then
     D.join_edit=nil
     G.FUNCS.exit_overlay_menu()
   end
 end
 local function steamMenu()
   local st=D.steam11
   if V.steamCode and st.on=='host' and st.room then V.steamCode.text=DUO_T('Code   ')..st.room end
   local q=V.inviteBox
   if q and G.OVERLAY_MENU~=q.box then V.inviteBox=nil
   elseif q and now()>=q.at then
     q.at=now()+1
     if st.drv and st.room and contactKey(st.drv.contacts())~=q.key then G.FUNCS.v11Invite() end
   end
   local p=V.steamPage
   if not p then return end
   if G.OVERLAY_MENU~=p.box then V.steamPage=nil
   elseif now()>=p.at then
     p.at=now()+1
     if roomKey(st.drv.friends())~=p.key then G.FUNCS.v11Steam() end
   end
 end
 G.FUNCS.v11SetCol=function(args)
   local idx=(args and args.to_key or 1)-1
   D.cfg.col11=tostring(math.max(0,math.min(5,idx)))
   if D.slot and not applyColor(D.slot,D.cfg.col11) then D.toast(DUO_T('Your partner already uses that color')) end
   D.save_cfg();V.nextHello=0
 end
 -- Pause before creating the selectors: while paused, the engine does not move anything created outside the pause
 G.FUNCS.v11Profile=function()
   G.SETTINGS.paused=true
   V.draft={text=plainNick(D.cfg.nick11)}
   local ci=math.max(0,math.min(5,math.floor(tonumber(D.cfg.col11) or 0)))+1
   page({title(DUO_T('Your nickname and color')),vrow({create_text_input{ref_table=V.draft,ref_value='text',max_length=10,prompt_text=DUO_T('Nickname'),w=4.5,h=.69}}),
     menu_text(DUO_T('Up to 10 letters or numbers, no accents'),.30),
     create_option_cycle{label=DUO_T('Your color'),options=colourNames(),scale=.72,w=4.5,current_option=ci,opt_callback='v11SetCol'},
     btn('v11SaveNick',DUO_T('Save'),G.C.GREEN),menu_text(DUO_T('Tab   View table      Esc   Back'),.36),
     menu_text(DUO_T('Right click   Ping the table'),.34),
     menu_text(DUO_T('Run info   /   Poker hands   Team level'),.33)},'duo_menu')
 end
 G.FUNCS.v11SaveNick=function()
   D.cfg.nick11=nick(V.draft.text);if D.slot then applyColor(D.slot,D.cfg.col11) end;D.save_cfg();V.nextHello=0;G.FUNCS.duo_menu()
 end
 G.FUNCS.v11Windows=function()
   G.SETTINGS.paused=true
   local opts={}
   for i=2,D.MAX_PLAYERS do opts[#opts+1]=tostring(i) end
   page({title(DUO_T('Windows and connection')),
     create_option_cycle{label=DUO_T('Windows on this PC'),options=opts,scale=.75,w=5,current_option=D.cfg.windows-1,opt_callback='duo_set_windows'},
     create_option_cycle{label=DUO_T('Connection'),options={DUO_T('This PC only'),DUO_T('LAN / VPN')},scale=.75,w=5,current_option=D.cfg.net=='on' and 2 or 1,opt_callback='duo_set_net'},
     btn('duo_windows_menu',DUO_T('Layout and controllers'))},'duo_menu')
 end
 local origHandRow=create_UIBox_current_hand_row
 if origHandRow then
   function create_UIBox_current_hand_row(handname,simple,...)
     local row=origHandRow(handname,simple,...)
     if simple or not row or not row.nodes or not row.nodes[1] or not row.nodes[1].nodes then return row end
     if not D.coop() or D.cfg.view=='off' or D.view then return row end
     local p=D.others()[1]
     local m=V.data(p)
     local hi=hand(handname)
     local lv=(m and m.lv and hi>0) and valid(m.lv[hi]) or 0
     local pcol=D.PLAYER_COLOURS[p and p.slot or (D.slot==2 and 1 or 2)] or G.C.PURPLE
     local bg=lv>0 and pcol or {.14,.18,.22,1}
     local rim=lv>0 and {pcol[1]*0.45+0.55,pcol[2]*0.45+0.55,pcol[3]*0.45+0.55,1} or {.32,.38,.44,1}
     local txt=lv>0 and (localize('k_level_prefix')..tostring(math.floor(lv))) or '-'
     local tcol=lv>0 and G.C.UI.TEXT_LIGHT or {.62,.68,.74,1}
     local pill={n=G.UIT.C,config={align='cm',padding=0.01,r=0.1,colour=bg,minw=1.22,outline=0.8,outline_colour=rim,emboss=0.03},nodes={
       {n=G.UIT.T,config={text=txt,scale=0.43,colour=tcol,shadow=true}}
     }}
     local gap={n=G.UIT.B,config={w=0.09,h=0.01}}
     table.insert(row.nodes[1].nodes,1,gap)
     table.insert(row.nodes[1].nodes,1,pill)
     return row
   end
 end

 local function visible(c)
   return c and not c.REMOVED and c.VT and not c.duoMasked and c.facing~='back' and c.sprite_facing~='back'
 end
 local function at(x,y)
   local ox,oy,u=room()
   x,y=x-ox*u,y-oy*u
   local chosen,rank
   for id,c in pairs(D.view.cards or {}) do
     local t=c.VT
     if visible(c) and x>=t.x*u and x<=(t.x+t.w)*u and y>=t.y*u and y<=(t.y+t.h)*u and (not rank or (c.rank or 0)>rank) then
       chosen,rank=id,c.rank or 0
     end
   end
   return chosen
 end
 local function locate(id)
   for _,k in ipairs({'jokers','consumeables','hand','play','shop_jokers','shop_booster','shop_vouchers','pack_cards'}) do
     local a=G[k]
     if a and not a.REMOVED then
       for _,c in ipairs(a.cards or {}) do if c.sort_id==id and visible(c) then return c end end
     end
   end
 end
 local function ending(win)
   -- also if the partner left before the end of this run
   local gone=V.run==G.GAME and V.peer or nil
   if not G.GAME.duo or not (D.coop() or gone) then return end
   local p=D.others()[1] or gone
   V.final={g=G.GAME,win=win,p=p,at=now(),best=V.bestDuoScore and V.bestDuoScore() or 0}
   V.show=true;V.endBox=nil
   if V.recordHistory then pcall(V.recordHistory,win,p) end
   if V.bestDuoScore then V.final.best=math.max(V.final.best or 0,V.bestDuoScore()) end
   D.log('V11 summary win=%s',tostring(win))
 end
 local win,loss=create_UIBox_win,create_UIBox_game_over
 function create_UIBox_win(...)local t=win(...);ending(true);return t end
 function create_UIBox_game_over(...)local t=loss(...);ending(false);return t end
 local function finished()
   return V.final and V.final.g==G.GAME and G.OVERLAY_MENU and V.final.box==G.OVERLAY_MENU
 end
 local press,release,key=love.mousepressed,love.mousereleased,love.keypressed
 function love.mousepressed(x,y,b,...)
   if finished() then
     local a=V.endBox
     if V.show or (a and x>=a.x and x<=a.x+a.w and y>=a.y and y<=a.y+a.h) then
       V.show=not V.show;V.ignore=b;return
     end
   end
   if b==2 and D.view and not D.view.deck and not G.OVERLAY_MENU and D.coop() then
     V.ignore=b
     if now()>(V.nextMark or 0) then
       V.nextMark=now()+.35
       local id=at(x,y)
       local nx,ny=normMouse(x,y)
       V.mark={id=id,x=nx,y=ny,p=D.view.P,slot=D.slot,at=now(),localView=D.view}
       sfx('chips1',0.72,0.32)
       D.send({t='mark11',id=D.run_id(),to=D.view.P.uid,c=id or 0,x=fmtN(nx),y=fmtN(ny),r=D.view.snap and D.view.snap.round or G.GAME.round})
     end
     return
   end
   return press(x,y,b,...)
 end
 function love.mousereleased(x,y,b,...)
   if V.ignore==b then V.ignore=nil;return end
   if release then return release(x,y,b,...) end
 end
 function love.keypressed(k,scan,rep,...)
   if finished() and V.show and (k=='escape' or k=='return' or k=='space') then V.show=false;return end
   if k=='tab' and rep and D.coop() then return end
   return key(k,scan,rep,...)
 end
 local function sendCursor()
   local to={}
   if D.coop() and D.cfg.view~='off' and not G.OVERLAY_MENU then
     if D.view then
       if not D.view.deck then to[D.view.P.uid]='0' end
     else
       for uid in pairs(D.watchers) do to[uid]='1' end
     end
   end
   V.curTo=V.curTo or {}
   for uid,c in pairs(V.curTo) do
     if to[uid]~=c.own then
       D.send({t='cur11',id=D.run_id(),to=uid,own=c.own,off=1})
       V.curTo[uid]=nil
     end
   end
   if not next(to) then return end
   local t=now()
   local nx,ny=normMouse()
   for uid,own in pairs(to) do
     local c=V.curTo[uid]
     if not c then c={own=own,next=0,beat=0};V.curTo[uid]=c end
     local moved=not c.x or math.abs(nx-c.x)>0.002 or math.abs(ny-c.y)>0.002
     if t>=c.next and (moved or t>c.beat) then
       c.next,c.beat,c.x,c.y=t+.05,t+.75,nx,ny
       D.send({t='cur11',id=D.run_id(),to=uid,own=own,x=fmtN(nx),y=fmtN(ny)})
     end
   end
 end
 local function tick()
   if V.final then
     if V.final.g~=G.GAME or (V.final.box and not finished()) then V.final=nil;V.show=nil
     elseif G.OVERLAY_MENU then V.final.box=G.OVERLAY_MENU end
   end
   if V.hint then V.hint.text=V.vote and DUO_T('Waiting for partner...') or '' end
   if D.slot and V.colSlot~=D.slot then V.colSlot=D.slot;V.colIdx={};V.nextHello=0;applyColor(D.slot,D.cfg.col11) end
   syncMenu()
   if D.steam11 then steamMenu() end
   if D.update11 then updateMenu() end
   local running=D.coop()
   if D.role=='host' and V.wasRunningId and not running then
     D.send({t='menu11',id=V.wasRunningId})
     V.wasRunningId=nil
   elseif D.role=='host' and running then
     V.wasRunningId=D.run_id()
   end
   if not running then
     V.leavingMenu=nil
     V.cursors={};V.cursorDraw={}
     V.curTo=nil
     return
   end
   if V.run~=G.GAME then
     V.run=G.GAME;V.reportKey=nil;V.mark=nil;V.react=nil;V.news=nil;V.last={};V.peer=nil;V.cursors={};V.cursorDraw={};V.feed={me={},peer={}}
     local s=stats()
     if not s.start then s.start=G.GAME.round end
   end
   V.peer=D.others()[1] or V.peer
   report()
   pcall(sendCursor)
   if V.view~=D.view then
     V.view=D.view;V.fade=now()
   end
 end
 local update=D.update
 function D.update(dt)
   update(dt)
   local ok,e=pcall(tick)
   if not ok and not V.bad then V.bad=true;D.log('ERR v11 tick %s',tostring(e)) end
 end
 local function hint(lg,label,box,x,y,w,h,text)
   box(x,y,w,h,{.09,.14,.17,.97})
   label(text,x+h*.12,y+h*.1,w-h*.24,h*.80,G.C.WHITE)
 end
 function V.part(p,xx,side,h,pad,label,box,lg,eval,needsHand,sw)
   if eval or needsHand or not p.uid then return 0 end
   local peer=D.peers[p.uid]
   local m=V.data(peer)
   if not m or tonumber(m.r)~=G.GAME.round then return 0 end
   local w=math.floor(.53*h)
   local x=xx+side-2*w-4*pad
   local by=math.max(2,pad)+2*pad
   local bh=h-5*pad
   local n=valid(m.h)
   local glow=n==1 and not G.SETTINGS.reduced_motion and .5+.5*math.cos(now()*5) or 0
   box(x-pad,by,2*w+2*pad,bh,{.07,.11,.16,1})
   for i,col in ipairs({G.C.BLUE,G.C.RED}) do
     local dx=x+(i-1)*w
     if i==1 and n==1 then
       lg.setColor(1,.78,.19,.6+.4*glow)
       lg.rectangle('fill',dx,by,w,bh,pad,pad)
       col={.14,.16,.21,1}
     end
     label(i==1 and tostring(n) or tostring(valid(m.d)),dx,by,w,bh,col)
   end
   local mx,my=love.mouse.getPosition()
   if mx>=xx and mx<=xx+side and my<h then
     local tw=math.min(sw*.55,h*8)
     local tx=math.max(0,math.min(sw-tw-pad,xx+side-tw))
     local t=n..DUO_T(' hands   /   ')..valid(m.d)..DUO_T(' discards')
     if valid(m.last)>0 then t=hn(m.last)..'   +'..number_format(valid(m.value)) end
     if mx>=x-pad then t=n..(n==1 and DUO_T(' hand') or DUO_T(' hands'))..'   /   '..valid(m.d)..DUO_T(' discards') end
     hint(lg,label,box,tx,h+pad,tw,h*.77,t)
   end
   return 2*w+3*pad
 end

 local function results(lg,box,label,sw,sh,h)
   if not finished() then return end
   local f=V.final
   local p=f.p
   local m=V.data(p) or {}
   local s=stats()
   local C=G.C
   local gold,white,ink=C.GOLD,C.WHITE,{.09,.14,.17,1}
   if not V.show then
     local w=math.min(sw*.38,h*6)
     V.endBox={x=sw-w-6,y=5,w=w,h=h}
     box(sw-w-6,5,w,h,C.PURPLE)
     label(DUO_T('Co-op summary'),sw-w,6,w-12,h-3,white)
     return
   end
   lg.setColor(.025,.04,.06,.81);lg.rectangle('fill',0,0,sw,sh)
   local u=math.min(sw/18,sh/13.2)
   local w,ht=16*u,11.7*u
   local lift=G.SETTINGS.reduced_motion and 0 or math.max(0,1-(now()-f.at)*4)
   local x,y=(sw-w)/2,(sh-ht)/2+lift*u*.5
   local function panel(dx,dy,dw,dh,col)box(x+dx*u,y+dy*u,dw*u,dh*u,col)end
   local function text(t,dx,dy,dw,dh,col)label(t,x+dx*u,y+dy*u,dw*u,dh*u,col or white)end
   panel(-.08,-.08,16.16,11.86,f.win and gold or C.GREY)
   panel(0,0,16,11.7,ink)
   text(f.win and DUO_T('Team victory!') or DUO_T('Game over'),.5,.21,15,.88,f.win and gold or white)
   local mine,theirs=s.points,valid(m.pts)
   local total=mine+theirs
   local function share(n)return total>0 and string.format('%.1f%%',100*n/total) or '0%' end
   local fav,max=0,0
   for i,k in ipairs(V.hands) do
     local a=G.GAME.hands[k]
     if a and (a.played or 0)>max then max=a.played;fav=i end
   end
   local rows={
     {DUO_T('Points'),number_format(mine),number_format(theirs)},
     {DUO_T('Contribution'),share(mine),share(theirs)},
     {DUO_T('Best hand'),hn(s.high),hn(m.high)},
     {DUO_T('Best score'),number_format(s.best),number_format(valid(m.best))},
     {DUO_T('Most played'),hn(fav),hn(m.fav)},
     {DUO_T('Money spent'),'$'..number_format(s.spent),'$'..number_format(valid(m.spent))},
     {DUO_T('Jokers bought'),tostring(s.bought),tostring(valid(m.b))},
     {DUO_T('Blinds saved'),tostring(s.saved),tostring(valid(m.saved))}
   }
   text(DUO_T('Total  ')..number_format(total),.31,1.38,5,.59,gold)
   if f.best and f.best>0 then text(DUO_T('Record  ')..number_format(f.best),.31,1.94,5,.36,white) end
   for i,a in ipairs({name(),p and name(p) or DUO_T('Partner')}) do
     local dx=5.57+(i-1)*5.08
     panel(dx,1.28,4.9,.82,D.PLAYER_COLOURS[i==1 and D.slot or p and p.slot or (D.slot==2 and 1 or 2)] or C.PURPLE)
     text(a,dx+.12,1.37,4.66,.6)
   end
   for i,a in ipairs(rows) do
     local dy=2.31+(i-1)*.97
     panel(.30,dy,15.40,.875,i%2==1 and {.2,.27,.3,1} or {.16,.22,.25,1})
     text(a[1],.44,dy+.15,4.99,.56)
     text(a[2],5.66,dy+.15,4.73,.56,gold)
     text(m.pts and a[3] or '-',10.74,dy+.15,4.73,.56,gold)
   end
   panel(.31,10.37,15.38,1,C.ORANGE)
   text(DUO_T('Continue'),.5,10.5,15,.7)
 end
 -- '#' outline, H highlight, C player color, D shadow. The tip is column 1, row 1 (from 0)
 local PIXEL_CURSOR={
   '.#.........',
   '#H#........',
   '#HC#.......',
   '#HCC#......',
   '#HCCC#.....',
   '#HCCCC#....',
   '#HCCCCC#...',
   '#HCCCCCC#..',
   '#HCCCCCCC#.',
   '#HCCCCDDDD#',
   '#HCCCCD###.',
   '#HCDCCC#...',
   '#HD#HCCD#..',
   '#D#.#CCD#..',
   '.#..#HCCD#.',
   '.....#DD#..',
   '......##...',
 }
 local function drawCursors(lg,box,label,sw,sh,h,t)
   for uid,cur in pairs(V.cursors or {}) do
     local shown
     if cur.own then shown=D.view and D.view.P==cur.p else shown=D.watchers[uid] end
     if t-cur.at>2.5 or not cur.p or not cur.p.on or not shown then
       V.cursors[uid]=nil;V.cursorDraw[uid]=nil
     elseif cur.own or not D.view then
       local d=V.cursorDraw[uid]
       if not d then d={x=cur.x,y=cur.y};V.cursorDraw[uid]=d end
       local k=0.34
       d.x=d.x+(cur.x-d.x)*k
       d.y=d.y+(cur.y-d.y)*k
       local ps=math.max(2,math.floor(h*0.066))
       local px,py=toScreen(d.x,d.y,sw,sh)
       px,py=math.floor(px+0.5)-ps,math.floor(py+0.5)-ps
       local col=D.PLAYER_COLOURS[cur.p.slot] or G.C.RED
       local hi={math.min(1,col[1]*0.55+0.48),math.min(1,col[2]*0.55+0.48),math.min(1,col[3]*0.55+0.48),1}
       -- Hard retro drop shadow
       lg.setColor(0,0,0,0.45)
       for ry,row in ipairs(PIXEL_CURSOR) do
         for rx=1,#row do
           if row:sub(rx,rx)~='.' then
             lg.rectangle('fill',px+(rx-1)*ps+ps,py+(ry-1)*ps+ps,ps,ps)
           end
         end
       end
       -- Crisp pixel-art body
       for ry,row in ipairs(PIXEL_CURSOR) do
         for rx=1,#row do
           local ch=row:sub(rx,rx)
           if ch=='#' then
             lg.setColor(0.05,0.06,0.09,1)
             lg.rectangle('fill',px+(rx-1)*ps,py+(ry-1)*ps,ps,ps)
           elseif ch=='C' then
             lg.setColor(col[1],col[2],col[3],1)
             lg.rectangle('fill',px+(rx-1)*ps,py+(ry-1)*ps,ps,ps)
           elseif ch=='H' then
             lg.setColor(hi[1],hi[2],hi[3],1)
             lg.rectangle('fill',px+(rx-1)*ps,py+(ry-1)*ps,ps,ps)
           elseif ch=='D' then
             lg.setColor(col[1]*0.68,col[2]*0.68,col[3]*0.68,1)
             lg.rectangle('fill',px+(rx-1)*ps,py+(ry-1)*ps,ps,ps)
           end
         end
       end
       -- Retro pixel badge next to tail
       local tag=name(cur.p)
       local th=math.max(12,math.floor(h*0.39))
       local tw=math.max(th*1.75,math.min(sw*0.18,math.floor(#tag*th*0.48+th*0.72)))
       local tx=px+12*ps
       local ty=py+12*ps
       if tx+tw>sw-4 then tx=px-tw-ps end
       if ty+th>sh-4 then ty=py-th-ps end
       local b=math.max(2,math.floor(ps*0.75))
       -- Hard pixel shadow
       lg.setColor(0,0,0,0.5)
       lg.rectangle('fill',tx+b,ty+b,tw,th)
       -- Black pixel border
       lg.setColor(0.05,0.06,0.09,1)
       lg.rectangle('fill',tx-b,ty-b,tw+2*b,th+2*b)
       -- Dark Balatro slate body
       lg.setColor(0.14,0.18,0.22,0.97)
       lg.rectangle('fill',tx,ty,tw,th)
       -- Colored bottom accent bar
       lg.setColor(col[1],col[2],col[3],1)
       lg.rectangle('fill',tx,ty+th-math.max(2,b),tw,math.max(2,b))
       label(tag,tx+b*1.5,ty+1,tw-b*3,th-math.max(3,b),G.C.WHITE)
     end
   end
 end
 -- Ping: arrow that bounces three times with its tip on the marked point (13x13 with outline)
 local PING_ARROW={
   '...#######...',
   '...#HCCCD#...',
   '...#HCCCD#...',
   '...#HCCCD#...',
   '...#HCCCD#...',
   '####HCCCD####',
   '#HHHHCCCCCCD#',
   '.#HCCCCCCCD#.',
   '..#HCCCCCD#..',
   '...#HCCCD#...',
   '....#HCD#....',
   '.....#D#.....',
   '......#......',
 }
 local function drawPing(lg,px,py,t,h,col,still)
   if t>=1.58 then return end
   local ps=math.max(2,math.floor(h*0.066))
   px,py=math.floor(px+.5),math.floor(py+.5)
   local up=py<26*ps -- no room above: it goes below and points up
   local size,b,squash=1,0,1
   if not still then
     if t<.14 then local k=t/.14-1;size=1+2.7*k*k*k+1.7*k*k
     elseif t>1.4 then size=1-(t-1.4)/.18 end
     b=math.abs(math.cos(6.6*t))*11*(1-.38*t)
     if b<1.6 then squash=.84 end
   end
   if size<=.05 then return end
   local function dot(x,y,w,ht)lg.rectangle('fill',x,y,w,ht)end
   local r=math.floor((5-b*.25)*math.min(1,size)+.5)
   lg.setColor(0,0,0,.35)
   dot(px-r*ps-math.floor(ps/2),up and py-3*ps or py+ps,(2*r+1)*ps,2*ps)
   local rows=#PING_ARROW
   local cols=#PING_ARROW[1]
   local dw=math.max(1,math.floor(cols*size*(2-squash)+.5))
   local dh=math.max(1,math.floor(rows*size*squash+.5))
   local lift=math.floor(b*ps+.5)
   local x0=px-math.floor(dw*ps/2)
   local y0=up and py+lift or py-lift-dh*ps
   local pal={['#']={.05,.06,.09,1},C={col[1],col[2],col[3],1},D={col[1]*.68,col[2]*.68,col[3]*.68,1},
     H={math.min(1,col[1]*.55+.48),math.min(1,col[2]*.55+.48),math.min(1,col[3]*.55+.48),1}}
   for y=0,dh-1 do
     local ry=math.floor((y+.5)*rows/dh)
     local row=PING_ARROW[up and rows-ry or ry+1]
     for x=0,dw-1 do
       local rx=math.floor((x+.5)*cols/dw)+1
       local c=pal[row:sub(rx,rx)]
       if c then lg.setColor(c);dot(x0+x*ps,y0+y*ps,ps,ps) end
     end
   end
   local k=(t-.24)/.35
   if not still and k>=0 and k<=1 then
     local d=12*(1-(1-k)^3)
     local s=(k<.45 and 2 or 1)*ps
     for i=0,5 do
       local a=i/6*2*math.pi+.3
       local q=d*(i%2==1 and .72 or 1)
       lg.setColor(i%2==1 and G.C.GOLD or {1,1,1,1})
       dot(math.floor(px+math.cos(a)*q*ps-s/2),math.floor(py+math.sin(a)*q*.75*ps-s/2),s,s)
     end
   end
 end
 local function drawBuyToast(lg,box,label,sw,sh,h,pad,startX,t)
   local n=V.news
   if not n or t>=V.newsEnd then return end
   local dur=3.2
   local age=t-(n.at or (V.newsEnd-dur))
   if age<0 or age>dur then return end
   local still=G.SETTINGS.reduced_motion
   local easeIn=still and 1 or math.min(1,age/0.22)
   local easeOut=still and 1 or math.min(1,(dur-age)/0.3)
   local alpha=math.max(0,math.min(easeIn,easeOut))
   local slide=still and 0 or (1-easeIn)*h*0.9
   local col=n.kind=='sell' and G.C.RED or (n.kind=='vouch' and G.C.GOLD or (D.PLAYER_COLOURS[n.slot] or G.C.GOLD))
   local cw=math.max(168,math.min(sw*0.36,h*6.9))
   local ch=math.max(66,math.floor(h*2.18))
   local jw=math.floor(ch*0.66)
   local jh=math.floor(ch*0.90)
   local x=math.max(pad,math.min(sw-cw-pad,startX))+slide*0
   local y=h+pad*2-slide*0.55
   -- Drop shadow
   lg.setColor(0,0,0,0.42*alpha)
   lg.rectangle('fill',x+3,y+4,cw,ch,8,8)
   -- Outer beveled border in player color
   lg.setColor(col[1],col[2],col[3],0.95*alpha)
   lg.rectangle('fill',x-2,y-2,cw+4,ch+4,9,9)
   -- Dark Balatro slate card body
   lg.setColor(0.085,0.125,0.155,0.97*alpha)
   lg.rectangle('fill',x,y,cw,ch,7,7)
   -- Subtle header accent bar
   lg.setColor(col[1],col[2],col[3],0.22*alpha)
   lg.rectangle('fill',x+2,y+2,cw-4,math.floor(ch*0.38),6,6)
   -- Joker image slot
   local ix=x+pad*2
   local iy=y+math.floor((ch-jh)/2)
   lg.setColor(0.04,0.06,0.09,0.85*alpha)
   lg.rectangle('fill',ix-1,iy-1,jw+2,jh+2,5,5)
   local qinfo=jokerQuad(n.key,n.set)
   if qinfo then
     local sx=jw/qinfo.px
     local sy=jh/qinfo.py
     local sc=math.min(sx,sy)
     local dw,dh=qinfo.px*sc,qinfo.py*sc
     local dx,dy=ix+(jw-dw)/2,iy+(jh-dh)/2
     lg.setColor(1,1,1,alpha)
     lg.draw(qinfo.img,qinfo.quad,dx,dy,0,sc,sc)
     if qinfo.soul then lg.draw(qinfo.img,qinfo.soul,dx,dy,0,sc,sc) end
   else
     lg.setColor(col[1],col[2],col[3],0.7*alpha)
     lg.rectangle('fill',ix+2,iy+2,jw-4,jh-4,4,4)
   end
   -- Right text block
   local tx=ix+jw+pad*2.5
   local tw=cw-(tx-x)-pad*2
   lg.setColor(1,1,1,alpha)
   label(tostring(n.name)..'  '..tostring(n.labelTxt or DUO_T('+  Joker')),tx,y+ch*0.10,tw,ch*0.30,{col[1]*0.5+0.5,col[2]*0.5+0.5,col[3]*0.5+0.5,alpha})
   label(tostring(n.jname or n.key),tx,y+ch*0.43,tw,ch*0.46,{1,0.96,0.84,alpha})
   -- Bottom progress bar showing remaining duration
   local frac=math.max(0,1-age/dur)
   lg.setColor(col[1],col[2],col[3],0.8*alpha)
   lg.rectangle('fill',x+4,y+ch-4,(cw-8)*frac,2.5,1,1)
 end
 local function extra(lg,box,label,sw,sh,h,pad,startX)
   if finished() then results(lg,box,label,sw,sh,h);return end
   if not D.coop() or G.OVERLAY_MENU then return end
   local t=now()
   local still=G.SETTINGS.reduced_motion
   if V.fade and t-V.fade<.135 and not still then
     lg.setColor(.04,.12,.14,.56*(1-(t-V.fade)/.135));lg.rectangle('fill',0,0,sw,sh)
   end
   -- Partner's cursor: whoever is watching us, or whoever we are watching
   drawCursors(lg,box,label,sw,sh,h,t)
   -- Right-click ping
   if V.mark and t-V.mark.at<1.6 then
     local a=V.mark
     local age=t-a.at
     local col=D.PLAYER_COLOURS[a.slot or (a.p and a.p.slot) or D.slot] or G.C.GOLD
     local showCard=a.id and a.id>0 and ((a.localView and a.localView==D.view) or (not a.localView and not D.view))
     local c=showCard and (a.localView and D.view.cards[a.id] or locate(a.id)) or nil
     local px,py
     if a.x and a.y and ((a.localView and a.localView==D.view) or (not a.localView and not D.view)) then
       px,py=toScreen(a.x,a.y,sw,sh)
     elseif visible(c) then
       local ox,oy,u=room()
       px,py=(c.VT.x+0.5*c.VT.w+ox)*u,(c.VT.y+0.5*c.VT.h+oy)*u
     end
     if px and py then
       drawPing(lg,px,py,age,h,col,still)
     end
   end
   -- Visual Joker purchase notification card
   drawBuyToast(lg,box,label,sw,sh,h,pad,startX,t)
 end
 V.extra=extra
 V.tick=tick
 end
 setup11()
end


-- Connection through Steam's servers
do
 local function setupSteam11()
 -- 1) Channel: turns Steam messages into connections shaped like LuaSocket's.
 -- C asks to join, A accepts, D carries numbered data, X closes, H opens the session with a member.
 local function channel(drv,me)
   local N={conns={},queue={},drv=drv}
   local function drop(c)
     c.closed=true
     if N.conns[c.id]==c then N.conns[c.id]=nil end
   end
   local function conn(id,tok)
     local c={id=id,tok=tok,out=0,inn=0,buf=''}
     function c:settimeout() end
     function c:setoption() end
     function c:getpeername() return 'steam',0 end
     function c:receive(_,prefix)
       local i=self.buf:find('\n',1,true)
       if i then
         local line=self.buf:sub(1,i-1)
         self.buf=self.buf:sub(i+1)
         return (prefix or '')..line
       end
       return nil,self.closed and 'closed' or 'timeout',prefix or ''
     end
     function c:send(data)
       local sent,max=0,drv.max or 32768
       while sent<#data do
         if self.closed then return nil,'closed',sent end
         local part=data:sub(sent+1,sent+max)
         local r=drv.send(id,'D'..tok..string.format('%08x',self.out)..part)
         if r=='full' then return nil,'timeout',sent end
         if not r then drop(self);return nil,'closed',sent end
         self.out=self.out+1;sent=sent+#part
       end
       return sent
     end
     function c:close()
       if not self.closed then drv.send(id,'X'..tok);drop(self) end
     end
     return c
   end
   local function token()
     local t={}
     for i=1,8 do t[i]=string.format('%x',love.math.random(0,15)) end
     return table.concat(t)
   end
   function N.listen() N.mode='host' end
   function N.dial(id) N.mode='guest';N.target=id;N.tok=nil;N.nextC=0 end
   function N.poll(t)
     for _=1,512 do
       local id,data=drv.recv()
       if not id then break end
       local k,tok,c=data:sub(1,1),data:sub(2,9),N.conns[id]
       if k=='C' and N.mode=='host' and #tok==8 and drv.member(id) then
         if not c or c.tok~=tok then
           if c then drop(c) end
           c=conn(id,tok);N.conns[id]=c;N.queue[#N.queue+1]=c
         end
         drv.send(id,'A'..tok)
       elseif k=='A' and N.mode=='guest' and id==N.target and tok==N.tok and not c then
         c=conn(id,tok);N.conns[id]=c;N.queue[#N.queue+1]=c;N.tok=nil
       elseif k=='D' then
         if c and c.tok==tok then
           if tonumber(data:sub(10,17),16)==c.inn then c.inn=c.inn+1;c.buf=c.buf..data:sub(18)
           else c:close() end
         elseif drv.member(id) then drv.send(id,'X'..tok) end
       elseif k=='X' and c and c.tok==tok then drop(c) end
     end
     if N.mode=='host' and t>=(N.nextH or 0) then
       N.nextH=t+1
       for _,id in ipairs(drv.members()) do if id~=me and not N.conns[id] then drv.send(id,'H') end end
     elseif N.mode=='guest' and N.target and not N.conns[N.target] and t>=N.nextC then
       N.nextC=t+1;N.tok=N.tok or token();drv.send(N.target,'C'..N.tok)
     end
   end
   -- Same role as the listening socket
   function N:accept()
     while #self.queue>0 do
       local c=table.remove(self.queue,1)
       if not c.closed then return c end
     end
   end
   function N:settimeout() end
   function N:close()
     for _,c in pairs(N.conns) do drv.send(c.id,'X'..c.tok);c.closed=true end
     N.conns={};N.queue={};N.mode=nil;N.target=nil
   end
   return N
 end

 -- 2) Steam: functions from steam_api64.dll, the one the game already ships. All polled, no callbacks.
 local function steamDriver()
   local ffi=require('ffi')
   ffi.cdef[[
   typedef struct {int type;int size;union{uint64_t id;char raw[128];};} Duo11Ident;
   typedef struct Duo11Msg {void*data;int size;uint32_t conn;Duo11Ident peer;int64_t cud;int64_t at;int64_t num;
     void*ff;void*rel;int channel;int flags;int64_t ud;uint16_t lane;uint16_t pad;} Duo11Msg;
   void* SteamAPI_SteamNetworkingMessages_SteamAPI_v002();
   void* SteamAPI_SteamNetworkingUtils_SteamAPI_v004();
   void* SteamAPI_SteamMatchmaking_v009();
   void* SteamAPI_SteamFriends_v017();
   void* SteamAPI_SteamUser_v022();
   void* SteamAPI_SteamUtils_v010();
   int SteamAPI_ISteamNetworkingMessages_SendMessageToUser(void*,const Duo11Ident*,const void*,uint32_t,int,int);
   int SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel(void*,int,Duo11Msg**,int);
   void SteamAPI_SteamNetworkingMessage_t_Release(Duo11Msg*);
   void SteamAPI_ISteamNetworkingUtils_InitRelayNetworkAccess(void*);
   bool SteamAPI_ISteamNetworkingUtils_SetGlobalConfigValueInt32(void*,int,int);
   uint64_t SteamAPI_ISteamMatchmaking_CreateLobby(void*,int,int);
   uint64_t SteamAPI_ISteamMatchmaking_JoinLobby(void*,uint64_t);
   void SteamAPI_ISteamMatchmaking_LeaveLobby(void*,uint64_t);
   int SteamAPI_ISteamMatchmaking_GetNumLobbyMembers(void*,uint64_t);
   uint64_t SteamAPI_ISteamMatchmaking_GetLobbyMemberByIndex(void*,uint64_t,int);
   uint64_t SteamAPI_ISteamMatchmaking_GetLobbyOwner(void*,uint64_t);
   bool SteamAPI_ISteamMatchmaking_SetLobbyData(void*,uint64_t,const char*,const char*);
   const char* SteamAPI_ISteamMatchmaking_GetLobbyData(void*,uint64_t,const char*);
   uint64_t SteamAPI_ISteamUser_GetSteamID(void*);
   bool SteamAPI_ISteamUser_BLoggedOn(void*);
   bool SteamAPI_ISteamUtils_IsAPICallCompleted(void*,uint64_t,bool*);
   bool SteamAPI_ISteamUtils_GetAPICallResult(void*,uint64_t,void*,int,int,bool*);
   int SteamAPI_ISteamFriends_GetFriendCount(void*,int);
   uint64_t SteamAPI_ISteamFriends_GetFriendByIndex(void*,int,int);
   const char* SteamAPI_ISteamFriends_GetFriendPersonaName(void*,uint64_t);
   bool SteamAPI_ISteamFriends_SetRichPresence(void*,const char*,const char*);
   const char* SteamAPI_ISteamFriends_GetFriendRichPresence(void*,uint64_t,const char*);
   typedef struct {uint64_t game;uint32_t ip;uint16_t port;uint16_t query;uint64_t lobby;} Duo11Game;
   int SteamAPI_ISteamFriends_GetFriendPersonaState(void*,uint64_t);
   bool SteamAPI_ISteamFriends_GetFriendGamePlayed(void*,uint64_t,Duo11Game*);
   bool SteamAPI_ISteamMatchmaking_InviteUserToLobby(void*,uint64_t,uint64_t);
   void SteamAPI_RegisterCallback(void*,int);
   void SteamAPI_UnregisterCallback(void*);
   typedef void (*Duo11Run)(void*,void*,bool,uint64_t);
   typedef int (*Duo11Size)(void*);
   typedef struct {Duo11Run result;Duo11Run run;Duo11Size size;} Duo11Table;
   typedef struct {Duo11Table* table;uint8_t flags;int id;} Duo11Callback;
   ]]
   local S=ffi.load('steam_api64')
   local msgs,utils=S.SteamAPI_SteamNetworkingMessages_SteamAPI_v002(),S.SteamAPI_SteamNetworkingUtils_SteamAPI_v004()
   local mm,fr=S.SteamAPI_SteamMatchmaking_v009(),S.SteamAPI_SteamFriends_v017()
   local user,ut=S.SteamAPI_SteamUser_v022(),S.SteamAPI_SteamUtils_v010()
   for _,p in ipairs({msgs,utils,mm,fr,user,ut}) do if p==nil then error('Steam no responde') end end
   S.SteamAPI_ISteamNetworkingUtils_InitRelayNetworkAccess(utils)
   -- Send buffer and maximum rate: the partner's view sends bursts
   S.SteamAPI_ISteamNetworkingUtils_SetGlobalConfigValueInt32(utils,9,4194304)
   S.SteamAPI_ISteamNetworkingUtils_SetGlobalConfigValueInt32(utils,11,2097152)
   local function str(u) return (tostring(u):match('%d+')) end
   local ids={}
   local function big(s)
     if ids[s] then return ids[s] end
     local n=0ULL
     for d in s:gmatch('%d') do n=n*10+tonumber(d) end
     ids[s]=n
     return n
   end
   local idents={}
   local function ident(s)
     local i=idents[s]
     if not i then i=ffi.new('Duo11Ident');i.type=16;i.size=8;i.id=big(s);idents[s]=i end
     return i
   end
   local arr,fail,res=ffi.new('Duo11Msg*[1]'),ffi.new('bool[1]'),ffi.new('uint64_t[4]')
   local R={max=32768,channel=11}
   function R.online() return S.SteamAPI_ISteamUser_BLoggedOn(user) end
   function R.me() return str(S.SteamAPI_ISteamUser_GetSteamID(user)) end
   function R.pump() if G.STEAM and G.STEAM.runCallbacks then G.STEAM.runCallbacks() end end
   function R.send(id,data)
     -- 41 = reliable, no delay, and reopens the session if it dropped
     local r=S.SteamAPI_ISteamNetworkingMessages_SendMessageToUser(msgs,ident(id),data,#data,41,R.channel)
     if r==1 then return true end
     if r==25 then return 'full' end
     return false
   end
   function R.recv()
     if S.SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel(msgs,R.channel,arr,1)<1 then return end
     local m=arr[0]
     local id,data=str(m.peer.id),ffi.string(m.data,m.size)
     S.SteamAPI_SteamNetworkingMessage_t_Release(m)
     return id,data
   end
   function R.members()
     local t={}
     if R.lobby then
       for i=0,S.SteamAPI_ISteamMatchmaking_GetNumLobbyMembers(mm,big(R.lobby))-1 do
         t[#t+1]=str(S.SteamAPI_ISteamMatchmaking_GetLobbyMemberByIndex(mm,big(R.lobby),i))
       end
     end
     return t
   end
   function R.member(id)
     for _,m in ipairs(R.members()) do if m==id then return true end end
     return false
   end
   function R.create() R.lobby=nil;R.call={S.SteamAPI_ISteamMatchmaking_CreateLobby(mm,2,D.MAX_PLAYERS or 4),513,16} end
   function R.join(id) R.lobby=nil;R.call={S.SteamAPI_ISteamMatchmaking_JoinLobby(mm,big(id)),504,24} end
   -- nil: still in progress; true, room; false, reason
   function R.result()
     local c=R.call
     if not c or not S.SteamAPI_ISteamUtils_IsAPICallCompleted(ut,c[1],fail) then return end
     R.call=nil
     if not S.SteamAPI_ISteamUtils_GetAPICallResult(ut,c[1],res,c[3],c[2],fail) or fail[0] then return false,0 end
     local raw=ffi.cast('int*',res)
     if c[2]==513 then
       if raw[0]~=1 then return false,raw[0] end
       R.lobby=str(res[1])
     else
       if raw[4]~=1 then return false,raw[4] end
       R.lobby=str(res[0])
     end
     return true,R.lobby
   end
   function R.leave()
     if R.lobby then S.SteamAPI_ISteamMatchmaking_LeaveLobby(mm,big(R.lobby)) end
     R.lobby=nil;R.call=nil
   end
   function R.owner() return R.lobby and str(S.SteamAPI_ISteamMatchmaking_GetLobbyOwner(mm,big(R.lobby))) end
   function R.mark(v) S.SteamAPI_ISteamMatchmaking_SetLobbyData(mm,big(R.lobby),'duo11',v) end
   function R.marked() return ffi.string(S.SteamAPI_ISteamMatchmaking_GetLobbyData(mm,big(R.lobby),'duo11')) end
   -- Friends who are in Balatro see the room through their friends list
   function R.announce(code) S.SteamAPI_ISteamFriends_SetRichPresence(fr,'duo11',code or nil) end
   function R.friendRoom(id)
     local v=S.SteamAPI_ISteamFriends_GetFriendRichPresence(fr,big(id),'duo11')
     return v~=nil and ffi.string(v) or ''
   end
   function R.friends()
     local t={}
     for i=0,S.SteamAPI_ISteamFriends_GetFriendCount(fr,4)-1 do
       local id=str(S.SteamAPI_ISteamFriends_GetFriendByIndex(fr,i,4))
       local code=R.friendRoom(id)
       if code~='' then t[#t+1]={id=id,code=code,name=ffi.string(S.SteamAPI_ISteamFriends_GetFriendPersonaName(fr,big(id)))} end
     end
     return t
   end
   -- Steam friends who can get an invitation: those in Balatro first, then the rest online
   local played=ffi.new('Duo11Game[1]')
   function R.contacts()
     local t={}
     for i=0,S.SteamAPI_ISteamFriends_GetFriendCount(fr,4)-1 do
       local u=S.SteamAPI_ISteamFriends_GetFriendByIndex(fr,i,4)
       if S.SteamAPI_ISteamFriends_GetFriendPersonaState(fr,u)>0 then
         local st=2
         if S.SteamAPI_ISteamFriends_GetFriendGamePlayed(fr,u,played) and played[0].game~=0 then
           st=tonumber(played[0].game%16777216ULL)==2379780 and 1 or 3
         end
         t[#t+1]={id=str(u),name=ffi.string(S.SteamAPI_ISteamFriends_GetFriendPersonaName(fr,u)),state=st}
       end
     end
     table.sort(t,function(a,b)
       if a.state~=b.state then return a.state<b.state end
       local x,y=a.name:lower(),b.name:lower()
       if x~=y then return x<y end
       return a.id<b.id
     end)
     return t
   end
   function R.invite(id) return R.lobby and S.SteamAPI_ISteamMatchmaking_InviteUserToLobby(mm,big(R.lobby),big(id)) or false end
   function R.name(id) return ffi.string(S.SteamAPI_ISteamFriends_GetFriendPersonaName(fr,big(id))) end
   -- Steam delivers invitations as C++ callbacks: an object with a table of three functions.
   -- They only queue what arrived; nothing of the game runs inside Steam's call.
   R.events={}
   local kept={}
   function R.listen(id,size,read)
     local function got(_,data)
       pcall(function() R.events[#R.events+1]=read(ffi.cast('uint64_t*',data)) end)
     end
     local run,len=ffi.cast('Duo11Run',got),ffi.cast('Duo11Size',function() return size end)
     local tab=ffi.new('Duo11Table',{run,run,len})
     local cb=ffi.new('Duo11Callback');cb.table=tab;cb.id=id
     kept[#kept+1]={cb,tab,run,len}
     S.SteamAPI_RegisterCallback(cb,id)
   end
   function R.listenInvites()
     -- LobbyInvite_t: user, lobby, game. GameLobbyJoinRequested_t: lobby, user
     R.listen(503,24,function(u) return {id=str(u[0]),lobby=str(u[1])} end)
     R.listen(333,16,function(u) return {id=str(u[1]),lobby=str(u[0]),accepted=true} end)
   end
   function R.close()
     for _,k in ipairs(kept) do S.SteamAPI_UnregisterCallback(k[1]) end
     kept={}
   end
   return R
 end

 -- 3) Room codes: Steam lobbies share the high half of the number; the low half is enough.
 local ABC='0123456789ABCDEFGHJKMNPQRSTVWXYZ'
 local HIGH,LOW=25559040,4294967296 -- 0x01860000 and 2^32
 local function divide(s,by)
   local q,r={},0
   for d in s:gmatch('%d') do r=r*10+tonumber(d);q[#q+1]=math.floor(r/by);r=r%by end
   return (table.concat(q):gsub('^0+(%d)','%1')),r
 end
 local function code(lobby)
   local s,bits=lobby,{}
   for i=1,32 do s,bits[i]=divide(s,2) end
   if tonumber(s)~=HIGH then return lobby end
   local out={}
   for i=6,0,-1 do
     local v=0
     for b=4,0,-1 do v=v*2+(bits[i*5+b+1] or 0) end
     out[#out+1]=ABC:sub(v+1,v+1)
   end
   local c=table.concat(out)
   return c:sub(1,4)..'-'..c:sub(5)
 end
 local function lobbyOf(text)
   local s=tostring(text or ''):upper():gsub('[%s%-]','')
   if s:match('^%d+$') and #s>=17 and #s<=20 then return s end
   if #s~=7 then return end
   s=s:gsub('O','0'):gsub('[IL]','1')
   local low=0
   for ch in s:gmatch('.') do
     local i=ABC:find(ch,1,true)
     if not i then return end
     low=low*32+i-1
   end
   if low>=LOW then return end
   -- HIGH*2^32+low does not fit exactly in a Lua number: add it in 9-digit halves
   local lo,m=917155840+low,1000000000 -- HIGH*2^32 = 109775240 917155840
   return string.format('%d%09d',109775240+math.floor(lo/m),lo%m)
 end

 -- 4) Room: what the menu and the mod's networking use.
 local W={channel=channel,code=code,lobbyOf=lobbyOf}
 D.steam11=W
 function W.ready()
   if W.drv then
     if not W.drv.online() then return false,DUO_T('Steam is offline') end
     return true
   end
   if not G.STEAM then return false,DUO_T('Open Steam and restart the game') end
   local ok,d=pcall(steamDriver)
   if not ok then
     D.log('steam ERR %s',tostring(d))
     return false,DUO_T('Steam can\'t be used on this computer')
   end
   W.drv=d
   D.log('steam listo')
   return W.ready()
 end
 function W.leave()
   if not W.on then return end
   if W.net then W.net:close() end
   pcall(W.drv.announce,nil)
   pcall(W.drv.leave)
   W.on,W.net,W.room,W.host,W.joining=nil,nil,nil,nil,nil
   D.log('steam sala cerrada')
 end
 local function begin(mode)
   local ok,why=W.ready()
   if not ok then D.toast(why);return false end
   D.stop()
   W.on=mode
   W.net=channel(W.drv,W.drv.me())
   W.since,W.warned=love.timer.getTime(),nil
   W.keep=true
   return true
 end
 function W.start_host()
   if not begin('host') then return end
   W.net.listen()
   W.drv.create()
   D.start_host()
   W.keep=nil
   return true
 end
 function W.start_guest(text)
   local lobby=lobbyOf(text)
   if not lobby then D.toast(DUO_T('That code is not valid'));return end
   if not begin('guest') then return end
   W.lobby=lobby
   W.drv.join(lobby)
   D.start_guest()
   W.keep=nil
   return true
 end
 -- Guest: returns the connection once the host accepts it
 function W.connect() return W.net and W.net:accept() end
 -- Invitations: a notice for those that arrive, straight in for those accepted in Steam
 function W.joinInvite()
   local i=W.invited
   W.invited=nil
   if not i then return end
   if W.start_guest(i.lobby) and G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
 end
 function W.invites(t)
   if D.args.guest or D.args.bot and not D.args.steam11 then return end
   if not W.drv then
     if not G.STEAM or W.tried or not (G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI) then return end
     W.tried=true
     if not W.ready() then return end
   end
   if not W.listening then W.listening=true;W.drv.listenInvites() end
   if not W.on and t>=(W.nextPump or 0) then W.nextPump=t+.25;W.drv.pump() end
   while #W.drv.events>0 do
     local e=table.remove(W.drv.events,1)
     if e.lobby~=W.drv.lobby then
       e.name=W.drv.name(e.id);e.at=t
       W.invited=e
       D.log('steam invitacion aceptada=%s',tostring(e.accepted))
       if D.v11.onInvite then D.v11.onInvite(e) end
     end
   end
   local i=W.invited
   if not i then return end
   if t-i.at>300 then W.invited=nil
   elseif i.accepted and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not G.screenwipe then W.joinInvite() end
 end
 local WHY={[2]='That room no longer exists',[4]='The room is full',[0]='Steam did not respond'}
 local function giveUp(msg) D.toast(msg);D.stop() end
 function W.tick()
   if not W.on then return end
   local t=love.timer.getTime()
   if t>=(W.nextPump or 0) then W.nextPump=t+.1;W.drv.pump() end
   local ok,v=W.drv.result()
   if ok==true then
     if W.on=='host' then
       W.room=code(v)
       W.drv.mark(D.VERSION);W.drv.announce(W.room)
       D.log('steam sala %s',W.room)
     else W.joining=t end
   elseif ok==false then
     D.log('steam sala fallo %s',tostring(v))
     if W.on=='host' then giveUp(DUO_T('Steam couldn\'t create the room'));return
     elseif not W.host then giveUp(WHY[v] and DUO_T(WHY[v]) or DUO_T('Couldn\'t join the room'));return end
   end
   if W.joining then
     -- The room data can arrive a little after joining
     if W.drv.marked()~='' then
       W.joining=nil
       if not W.host then W.host=W.drv.owner();W.net.dial(W.host) end
       D.log('steam en la sala')
     elseif t-W.joining>4 then
       W.joining=nil
       if not W.host then giveUp(DUO_T('That is not a Balatro Coop room'));return end
     end
   end
   W.net.poll(t)
   if W.on=='host' and W.room and not W.drv.call and t>=(W.nextJoin or 0) then
     W.nextJoin=t+5
     if #W.drv.members()==0 then D.log('steam sala perdida, se crea otra');W.drv.create() end
   end
   if D.active then W.since,W.warned=t,nil
   elseif W.on=='guest' and not W.drv.call and t>=(W.nextJoin or 0) then
     W.nextJoin=t+5
     if W.host and t-W.since>12 then
       -- The host restarted the game: if they are a friend, their new room shows up in the list
       local fresh=lobbyOf(W.drv.friendRoom(W.host))
       if fresh and fresh~=W.lobby then W.drv.leave();W.lobby=fresh;W.drv.join(fresh)
       elseif not W.drv.member(W.host) then W.drv.leave();W.drv.join(W.lobby) end
       if not W.warned then W.warned=true;D.toast(DUO_T('No response from the host. Still trying')) end
     end
   end
 end
 local stop=D.stop
 if stop then
   D.stop=function(...)
     local r=stop(...)
     if not W.keep then W.leave() end
     return r
   end
 end
 local net=D.net_update
 if net then
   D.net_update=function(...)
     local ok,e=pcall(W.tick)
     if ok then ok,e=pcall(W.invites,love.timer.getTime()) end
     if not ok and W.err~=tostring(e) then W.err=tostring(e);D.log('ERR steam %s',W.err) end
     return net(...)
   end
 end
 local quit=love.quit
 love.quit=function(...) pcall(W.leave);if W.drv then pcall(W.drv.close) end;if quit then return quit(...) end end
 end
 setupSteam11()
end

-- Updates from GitHub
do
 local function setupUpdate11()
 local U={state='idle',api='https://api.github.com/repos/Mau8283/balatro-coop/releases/latest',
   from='https://github.com/Mau8283/balatro-coop/releases/download/'}
 D.update11=U
 local TEXT={idle='Not checked yet',checking='Checking for a new version...',latest='You have the latest version',
   loading='Downloading version %s...',ready='Version %s installed. Restart to use it'}
 function U.text()
   if U.state=='error' then return U.why end
   return string.format(DUO_T(TEXT[U.state]),tostring(U.version))
 end
 local function fail(why,detail)
   U.state,U.why='error',why
   D.log('actualizar ERR %s %s',why,tostring(detail or ''))
 end
 local function parts(v)
   local t={}
   for n in tostring(v):gsub('^v',''):gmatch('%d+') do t[#t+1]=tonumber(n) end
   return t
 end
 function U.newer(a,b)
   a,b=parts(a),parts(b)
   for i=1,math.max(#a,#b) do
     local x,y=a[i] or 0,b[i] or 0
     if x~=y then return x>y end
   end
   return false
 end
 -- What is needed from GitHub's response: the version and, for the ZIP, its address, size and hash
 function U.parse(body)
   local tag=body:match('"tag_name"%s*:%s*"v?([%d%.]+)"')
   if not tag then return end
   for url in body:gmatch('"browser_download_url"%s*:%s*"([^"]+%.zip)"') do
     if url:sub(1,#U.from)==U.from then
       local before=body:sub(1,(body:find(url,1,true)))
       local digest,size
       for d in before:gmatch('"digest"%s*:%s*"sha256:(%x+)"') do digest=d end
       for n in before:gmatch('"size"%s*:%s*(%d+)') do size=tonumber(n) end
       return tag,url,digest,size
     end
   end
   return tag
 end
 -- Networking runs in another thread so the game does not stall
 local WORK=[[
   local url,out=...
   local ok,https=pcall(require,'https')
   local ch=love.thread.getChannel(out)
   if not ok then ch:push(0);ch:push(tostring(https));return end
   local good,code,body=pcall(https.request,url,{method='get',headers={['User-Agent']='BalatroCoop'}})
   ch:push(good and tonumber(code) or 0)
   ch:push(good and body or tostring(code))
 ]]
 local job,serial=nil,0
 local function fetch(url,done)
   serial=serial+1
   job={ch='duo_update_'..serial,done=done,limit=love.timer.getTime()+90}
   job.th=love.thread.newThread(WORK)
   job.th:start(url,job.ch)
 end
 -- Windows stores paths in UTF-16: this way folders with accents work too
 local ffi,W32
 local function win()
   if W32 then return W32 end
   ffi=require('ffi')
   pcall(ffi.cdef,[[
   int MultiByteToWideChar(unsigned int,unsigned long,const char*,int,wchar_t*,int);
   int CopyFileW(const wchar_t*,const wchar_t*,int);
   int MoveFileExW(const wchar_t*,const wchar_t*,unsigned long);
   int DeleteFileW(const wchar_t*);
   unsigned long GetFileAttributesW(const wchar_t*);
   wchar_t* GetCommandLineW(void);
   int CreateProcessW(const wchar_t*,wchar_t*,void*,void*,int,unsigned long,void*,const wchar_t*,void*,void*);
   ]])
   W32=ffi.load('kernel32')
   return W32
 end
 local function wide(s)
   local k=win()
   s=s:gsub('/','\\')
   local n=k.MultiByteToWideChar(65001,0,s,-1,nil,0)
   local w=ffi.new('wchar_t[?]',n)
   k.MultiByteToWideChar(65001,0,s,-1,w,n)
   return w
 end
 local function exists(p) return win().GetFileAttributesW(wide(p))~=4294967295 end
 local function copy(a,b) return win().CopyFileW(wide(a),wide(b),0)~=0 end
 function U.folder()
   local dir=D.args.mod_dir or os.getenv('LOVELY_MOD_DIR') or love.filesystem.getAppdataDirectory()..'/Balatro/Mods'
   dir=dir:gsub('["/\\]+$','')
   if exists(dir..'/BalatroCoop/duo.lua') then return dir end
 end
 local FILES={'BalatroCoop/BalatroCoop.json','BalatroCoop/duo_lang.lua','BalatroCoop/lovely.toml','BalatroCoop/smods.lua',
   'PerfilCoop/lovely.toml','PerfilCoop/perfil.lua','BalatroCoop/duo.lua'}
 -- Nothing is touched until the whole package is verified. If a copy fails, the previous files are restored.
 function U.install(zip,want)
   local fs=love.filesystem
   local dir=U.folder()
   if not dir then return false,DUO_T('Can\'t find the mod folder') end
   local fd=fs.newFileData(zip,'duo_update.zip')
   if not fs.mount(fd,'duo_update_zip') then return false,DUO_T('The downloaded file can\'t be opened') end
   local new,why={},nil
   for _,f in ipairs(FILES) do
     local data=fs.read('duo_update_zip/Mods/'..f)
     if data then
       if f:match('%.lua$') and not loadstring(data) then why=DUO_T('The new version is damaged') end
       new[f]=data
     end
   end
   fs.unmount(fd)
   local main=new['BalatroCoop/duo.lua']
   if not main then why=DUO_T('The downloaded file doesn\'t contain the mod')
   elseif main:match("D%.VERSION = '([^']+)'")~=want then why=DUO_T('The downloaded version doesn\'t match the announced one') end
   if why then return false,why end
   local work='actualizar'
   fs.createDirectory(work)
   local base=fs.getSaveDirectory()..'/'..work..'/'
   local changed={}
   for _,f in ipairs(FILES) do
     -- PerfilCoop changes where saves are stored: only updated if it was already there
     if new[f] and exists(dir..'/'..f:match('^[^/]+')) then
       local flat=f:gsub('/','_')
       local had=exists(dir..'/'..f)
       local ok=fs.write(work..'/nuevo_'..flat,new[f]) and (not had or copy(dir..'/'..f,base..'antes_'..flat))
         and copy(base..'nuevo_'..flat,dir..'/'..f..'.nuevo')
         and win().MoveFileExW(wide(dir..'/'..f..'.nuevo'),wide(dir..'/'..f),9)~=0
       if ok then changed[#changed+1]={f=f,flat=flat,had=had}
       else
         win().DeleteFileW(wide(dir..'/'..f..'.nuevo'))
         for _,c in ipairs(changed) do
           if c.had then copy(base..'antes_'..c.flat,dir..'/'..c.f) else win().DeleteFileW(wide(dir..'/'..c.f)) end
         end
         return false,DUO_T('Couldn\'t write to the mod folder')
       end
     end
   end
   return true
 end
 function U.check(manual)
   if job or U.state=='ready' then return end
   U.state='checking'
   fetch(U.api,function(code,body)
     if code~=200 then return fail(code==0 and DUO_T('Can\'t reach GitHub') or DUO_T('GitHub gave a bad response. Try again later'),code) end
     local tag,url,digest,size=U.parse(body)
     if not tag then return fail(DUO_T('Can\'t understand GitHub\'s response')) end
     if not U.newer(tag,D.VERSION) then U.state='latest';D.log('actualizar al dia %s',tag);return end
     if not (url and digest and size) then return fail(DUO_T('The version ')..tag..DUO_T(' has no verifiable file')) end
     U.version,U.state=tag,'loading'
     D.log('actualizar hay %s',tag)
     fetch(url,function(c,zip)
       if c~=200 then return fail(DUO_T('Couldn\'t download version ')..tag,c) end
       local sum=love.data.encode('string','hex',love.data.hash('sha256',zip))
       if #zip~=size or sum~=digest:lower() then return fail(DUO_T('The download was damaged. Try again')) end
       local ran,ok,why=pcall(U.install,zip,tag)
       if not ran then return fail(DUO_T('Couldn\'t install the new version'),ok) end
       if not ok then return fail(why) end
       U.state='ready'
       D.log('actualizar instalada %s',tag)
     end)
   end)
 end
 function U.tick()
   if not U.begun then
     if not (G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI) then return end
     U.begun=true
     -- The second window on the same PC shares its files with the first one
     if D.cfg.upd11~='off' and not D.args.guest and not D.args.bot then U.check() end
   end
   local j=job
   if not j then return end
   local ch=love.thread.getChannel(j.ch)
   local err=j.th:getError()
   if ch:getCount()>=2 then job=nil;j.done(ch:pop(),ch:pop())
   elseif err or love.timer.getTime()>j.limit then job=nil;j.done(0,err or 'tiempo agotado') end
 end
 function U.restart()
   if U.state~='ready' then return end
   U.relaunch=true
   love.event.quit()
 end
 local quit=love.quit
 love.quit=function(...)
   local r
   if quit then r=quit(...) end
   if U.relaunch and not r then
     U.relaunch=nil
     pcall(function()
       local k=win()
       local start,info=ffi.new('int64_t[13]'),ffi.new('int64_t[3]')
       ffi.cast('uint32_t*',start)[0]=104
       k.CreateProcessW(nil,k.GetCommandLineW(),nil,nil,0,0,nil,nil,start,info)
     end)
   end
   return r
 end
 end
 setupUpdate11()
end
