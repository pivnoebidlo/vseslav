# Промпты для портретов героев (ADR-0055)

Единый стиль под летописный интерфейс (ADR-0053): «масляный портрет на доске,
Русь XI века, свечи, приглушённые землистые тона, видимые мазки». Результат —
`modules/base/assets/portraits/<id>.png` (≥ 512 px по стороне, квадрат или
вертикаль), поле `"portrait"` у персонажа в `rules/characters.json`.
После добавления файлов — запись в `CREDITS.md` тем же коммитом.

Общая часть стиля (в конец каждого промпта):

> Head and shoulders. Dark muted earth palette, plain dark umber background,
> visible painterly brushstrokes, no text, no watermark, no modern elements.

| id | Герой | Промпт (субъект) |
|---|---|---|
| `ratnik` | Эймунд, ратник-варяг | seasoned Varangian warrior in his 40s, chainmail under a dark green wool cloak, weathered angular face, gray-blond beard, calm tired eyes, candle light from the left |
| `lovchiy` | Горазд, ловчий | lean huntsman in his 30s, fur-trimmed hooded cloak of dark brown, a bow over his shoulder, sharp watchful gaze, short dark hair, stubble, forest dusk light |
| `volkhv` | Велемир, волхв | elderly volkhv — priest of the old Slavic gods, long gray beard, dark robe embroidered with simple folk ornament, wooden solar amulet, stern knowing eyes, warm firelight from below |
| `tat` | Тать | young thief in his 20s, dark worn leather garb, hood down, tousled dark hair, sly sharp eyes, a thin scar on his left cheek, half smile, cold moonlight |
| `yaryy` | Ярый | broad-shouldered berserk warrior in his 30s, wild copper-red hair and beard, bare shoulders under a bear-fur cloak, wide fierce grin, broken nose, small old scars, warm torchlight |
| `svyashchennik` | Священник | orthodox priest-monk in his 40s, black cassock, small iron cross on a cord, calm sad eyes, dark hair turning gray at the temples, thin ascetic face, soft candle glow |

Заформулировано для генератора изображений 2026-11-30; правки стиля вносить сюда же.
