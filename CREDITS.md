# Благодарности и чужие материалы

Правила — [docs/LICENSING.md](docs/LICENSING.md). Каждый внешний материал записывается здесь в том же коммите, в котором добавлен.

## Правила игры

This work includes material from the System Reference Document 5.2 ("SRD 5.2") by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2 is licensed under the Creative Commons Attribution 4.0 International License.

## 3D-модели

Временные фигуры тестовых боёв (фэнтезийный облик — до своих моделей эпохи).

| Файлы | Автор | Источник | Лицензия | Проверено |
|---|---|---|---|---|
| `modules/base/models/knight.glb`, `mage.glb`, `rogue.glb`, `rogue_hooded.glb`, `barbarian.glb` | Kay Lousberg ([kaylousberg.com](https://www.kaylousberg.com)) | [KayKit Character Pack: Adventurers 1.0](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) (`Characters/gltf`, `LICENSE.txt`) | CC0 1.0 | 2026-11-21 |
| `modules/base/models/skeleton_warrior.glb` | Kay Lousberg ([kaylousberg.com](https://www.kaylousberg.com)) | [KayKit Character Pack: Skeletons 1.0](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0) (`Characters/gltf`, `LICENSE.txt`) | CC0 1.0 | 2026-11-21 |

Файлы переименованы в `snake_case`, содержимое не менялось. Атрибуция для CC0 не обязательна, но мы её оставляем.

Окружение карты ([ADR-0033](docs/adr/0033-environment-props.md)): `.gltf` переведены в `.glb` скриптом `tools/import_kaykit_props.sh` (геометрия и текстура не менялись), имена — наши.

| Файлы | Автор | Источник | Лицензия | Проверено |
|---|---|---|---|---|
| `modules/base/props/`: `house_a`, `house_b`, `house_c`, `house_large`, `smithy`, `well`, `fence_wood`, `tree_a`, `tree_b`, `rock_a`, `rock_b`, `tent`, `barrel`, `crate`, `sack`, `wheelbarrow`, `lumber`, `weaponrack` (`.glb`) | Kay Lousberg ([kaylousberg.com](https://www.kaylousberg.com)) | [KayKit Medieval Hexagon Pack 1.0](https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0) (`Assets/gltf`, `LICENSE.txt`) | CC0 1.0 | 2026-11-22 |
| `modules/base/props/`: `chest`, `table_long`, `table`, `bed`, `shelves`, `shelf`, `barrel_small`, `keg`, `stool`, `chair`, `candle`, `trunk`, `box` (`.glb`, скачаны как есть) | Kay Lousberg ([kaylousberg.com](https://www.kaylousberg.com)) | [KayKit Dungeon Remastered 1.0](https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0) (`Assets/gltf`, `LICENSE.txt`) | CC0 1.0 | 2026-11-22 |
| `modules/base/props/`: `grave_a`, `grave_b`, `gravestone`, `gravemarker_a`, `gravemarker_b`, `crypt`, `tree_dead_a`, `tree_dead_b` (`.glb`) | Kay Lousberg ([kaylousberg.com](https://www.kaylousberg.com)) | [KayKit Halloween Bits 1.0](https://github.com/KayKit-Game-Assets/KayKit-Halloween-Bits-1.0) (`Assets/gltf`, `LICENSE.txt`) | CC0 1.0 | 2026-11-22 |
| `modules/base/surfaces/grass_*.png` (Grass004), `dirt_*.png` (Ground103), `planks_*.png` (Planks037A), `cliff_*.png` (Rock061): цвет, нормали (GL), шероховатость; нормали и шероховатость уменьшены до 512 px | ambientCG (Lennart Demes) | [ambientCG](https://ambientcg.com) ([Grass004](https://ambientcg.com/view?id=Grass004), [Ground103](https://ambientcg.com/view?id=Ground103), [Planks037A](https://ambientcg.com/view?id=Planks037A), [Rock061](https://ambientcg.com/view?id=Rock061)), [лицензия](https://ambientcg.com/license) | CC0 1.0 | 2026-11-22 |

## Инструменты

- [GUT](https://github.com/bitwes/Gut) — тесты, MIT (`addons/gut`, только для разработки, в сборку не входит).

## Портреты персонажей

| Файлы | Автор | Источник | Лицензия | Проверено |
|---|---|---|---|---|
| `modules/base/assets/portraits/*.png` | Команда Vseslav | Заглушки, сгенерированы скриптом `tools/make_placeholder_portraits.py` | Наш контент, CC BY-SA 4.0 ([ADR-0016](docs/adr/0016-licensing.md)) | 2026-11-30 |

Настоящие портреты по промптам `docs/mockups/portrait_prompts.md` заменят их без правок кода: поле `portrait` персонажа ([ADR-0055](docs/adr/0055-character-portraits.md)).
