# Формат JSON для USB HASP ключей

## Структура

```json
{
  "HASP Key": {
    "Name": "Название ключа",
    "Created": "Дата создания",
    "Password": "0xHEX",
    "Type": "0xHEX",
    "Memory": "0xHEX",
    "SN": "0xHEX",
    "Option": "0xHEX",
    "SecTable": "0xHEX",
    "NetMemory": "0xHEX",
    "Data": "0xHEX",
    "EDStruct": "0xHEX"
  }
}
```

## Поля

| Поле | Описание | Обязательное |
|------|----------|--------------|
| Name | Название ключа (строка) | Да |
| Created | Дата создания (строка) | Нет |
| Password | Пароль ключа (hex) | Да |
| Type | Тип ключа (hex) | Да |
| Memory | Тип памяти (hex) | Да |
| SN | Серийный номер (hex) | Да |
| Option | Опции (hex) | Да |
| SecTable | Таблица безопасности (hex) | Да |
| NetMemory | Сетевая память (hex) | Нет |
| Data | Данные ключа (hex) | Да |
| EDStruct | Структура ED (hex) | Да |

## Пример: 1С 20 лицензий

```json
{
  "HASP Key": {
    "Name": "1C:Enterprise 8.x, 20 licenses",
    "Created": "01.01.2005 00:00",
    "Password": "0x5b8b3293",
    "Type": "0x0A",
    "Memory": "0x04",
    "SN": "0x5b8b3293",
    "Option": "0x0101024a1f0000000000000000c9",
    "SecTable": "0x9a212c25de656c65",
    "NetMemory": "0x0300f00104ff1400fffffffe",
    "Data": "0x010000000000007049f52333b8746b015024b5d4fc275fa9251da1327477f9a71d088c3edc029e04ff00e53c19a3252da8af327e17d62c761a0bdbb60c33c0fd8d270587b3d965570ecd5916f82cb60cb1bae00aeb9a8f8636f6619204e212de3c39bc475e8cd077e0f5188fbd7214",
    "EDStruct": "0xad2a4e7aa1219ce626874110ca370a409883130430403d6b5c25aad7e1ec12486b65b0a639980d03f320e002184da10aca90ba8e621a17ca1489eb10970184c12838992ab03024847823b94390485f3c8c51a4305604cfdb880218a4a31819224433d4d605207f3d0e1aace6404c6b12d8e6d00c430340487854381f1d0d02908aae420a5295f5734c2972d60b023550d88d604180408810e4493ca05b24f0e804c34381cdd2d30a542c24205d24a0533612215042196088070e5e8eb203d80d35ae4d971c1e15b5a3826ae0556184e32014d82c341a1a6e28214f400dd35c058ea78152f3c633017d8809280229a4a1d39048f00f5d2c82dab481f26b01010101"
  }
}
```

## Конвертация из Windows реестра

### Исходный формат (REGEDIT4)

```
[HKEY_LOCAL_MACHINE\System\CurrentControlSet\services\viubdrv\Parameters\KEYValues\3B6D70CB]
"Name"="1C:Предприятие 8.x, 20 лицензий"
"SN"=dword:5b8b3293
"Type"=dword:0000000A
"Memory"=dword:00000004
"SecTable"=hex:9a,21,2c,25,de,65,6c,65
"Data"=hex:01,00,00,00,...
```

### Правила конвертации

1. **Строковые значения** - копировать как есть
2. **dword** - конвертировать в `0xHEX` формат
3. **hex** - убрать запятые, добавить `0x` префикс

### Примеры

```
"SN"=dword:5b8b3293          → "SN": "0x5b8b3293"
"Type"=dword:0000000A        → "Type": "0x0A"
"SecTable"=hex:9a,21,2c,25   → "SecTable": "0x9a212c25"
```

## Проверка JSON

```bash
# Проверить синтаксис
cat ключ.json | jq .

# Проверить загрузку
/usr/local/sbin/usbhasp ключ.json
```

## Множественные ключи

Можно создать несколько файлов в `/etc/usbhaspkey/`:

```
/etc/usbhaspkey/
├── 1c_20lic.json
├── 1c_50lic.json
└── custom_key.json
```

Все ключи будут загружены автоматически при запуске службы.
