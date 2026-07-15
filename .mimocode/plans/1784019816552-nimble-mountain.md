# Исправление CALIBERS и Mossberg

## Проблема
Я ошибочно добавил `.45 ACP` в `CALIBERS["Shotgun"]` и `5.45` в `CALIBERS["SR"]`. Пользователь указал, что:
- Shotgun должен использовать только `12 gauge`
- SR должен использовать только `7.62`

Также Mossberg 590A1 был ошибочно перекалиброван на `.45 ACP` — нужно вернуть на `12 gauge`.

## Изменения

### 1. `resources/WeaponData.gd` — CALIBERS
Вернуть к исходному виду:
```gdscript
const CALIBERS := {
    "Pistol": ["9mm", ".45 ACP"],
    "SMG": ["9mm", ".45 ACP"],
    "Shotgun": ["12 gauge"],           # ← убрать ".45 ACP"
    "AR": ["5.45", "7.62"],
    "MR": ["5.45", "7.62"],
    "SR": ["7.62"],                    # ← убрать "5.45"
}
```

### 2. `resources/weapons/mossberg590.tres`
Изменить `caliber` с `.45 ACP` обратно на `12 gauge`.

## Проверка
- Открыть любой дробовик в инспекторе → калибр = "12 gauge"
- Открыть СВД/Browning/M/28-30 → калибр = "7.62"
- Открыть Mossberg 590A1 → калибр = "12 gauge"
