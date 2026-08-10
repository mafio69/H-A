# HA.md – Home Assistant & Zigbee2MQTT – Raport Techniczny

> Ostatnia aktualizacja: 2026-08-05, Riki 🦎
> Jak trafisz tu jako "noworodek" – czytaj od początku, wszystko co trzeba wiedzieć jest tutaj.

---

## 🏗️ Architektura – co gdzie stoi

| Kontener | Obraz | Sieć | Porty |
|---|---|---|---|
| `home-assistant` | homeassistant/home-assistant:latest | host | 8123 |
| `zigbee2mqtt` | koenkk/zigbee2mqtt:latest (2.13.0) | host | 8181 (frontend, nieeksponowany) |
| `eclipse-mosquitto` | eclipse-mosquitto:latest | host | 1883, 8883 |
| `mariadb` | mariadb:latest | bridge | – |
| `matter-server` | ghcr.io/home-assistant-libs/python-matter-server:stable | host | – |
| `wyoming-piper` | rhasspy/wyoming-piper:latest | bridge | 10200 (TTS) |
| `wyoming-whisper` | rhasspy/wyoming-whisper:latest | bridge | 10300 (STT) |
| `duplicati` | linuxserver/duplicati:latest | bridge | 8200 (backup) |
| `portainer` | portainer/portainer-ce:lts | bridge | 9090 |
| `vscode` | codercom/code-server:latest | bridge | 8443 |

**Wszystko w:** `/home/mariusz/app/home-assistant-docker-compose/`
**docker-compose:** `/home/mariusz/app/home-assistant-docker-compose/docker-compose.yaml`
**Plik .env:** `/home/mariusz/app/home-assistant-docker-compose/.env` (uwaga: `ZIGBEE_ADAPTER_TTY=/dev/ttyACM0` jest NIEAKTUALNY – faktycznie używany jest `/dev/ttyUSB0`)

### HA config
- **Wersja:** 2026.7.0
- **Lokalizacja:** Starogard Gdański, lat=53.96, lon=18.53, TZ=Europe/Warsaw
- **Konfiguracja:** `/home/mariusz/app/home-assistant-docker-compose/config/home-assistant/configuration.yaml`
- **Automatyzacje:** `automations.yaml` (includowane)
- **HTTP:** Cloudflare tunnel → `trusted_proxies` ustawione
- **URL:** `http://192.168.1.172:8123` / `https://ha.virral.tech`
- **Token HA:** `~/.openclaw/workspace/.env` → `LONG_TOKEN_HA`

---

## 📡 Zigbee – kluczowe informacje

### Dongle
- **Model:** Sonoff Zigbee 3.0 USB Dongle Plus (Z-Stack)
- **Ścieżka hosta:** `/dev/serial/by-id/usb-ITead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_828c470f3c98ec118e20a3d044d80d13-if00-port0`
- **W kontenerze Z2M:** `/dev/ttyUSB0` (mapowane przez `devices:` w compose)
- **Kanał Zigbee:** 25
- **Adapter:** `zstack`

### Zigbee2MQTT config
- **Plik:** `/home/mariusz/app/home-assistant-docker-compose/config/zigbee2mqtt/configuration.yaml`
- **MQTT broker:** `mqtt://localhost`
- **Frontend:** port 8181 (wewnętrzny, nieeksponowany poza hostem)
- **Z2M w HA:** integracja MQTT discovery → urządzenia same się pojawiają w HA

### Uprawnienia – WAŻNE!
Problem który zabił Z2M przy pierwszym uruchomieniu: brak dostępu do `/dev/ttyUSB0`.
**Rozwiązanie (już wdrożone):**
1. W docker-compose: `devices:` (nie `volumes:`) dla dostępu do dongla
2. `group_add: ["20"]` – GID grupy `dialout` w kontenerze
3. Mariusz **NIE jest** w grupie `dialout` na hoście – i nie musi być, kontener Z2M ma group_add

### Konflikt ZHA vs Z2M
**ZHA i Z2M NIE MOGĄ działać jednocześnie** na tym samym donglu. Używamy **tylko Z2M**.
Jeśli HA pokazuje okno konfiguracji ZHA → **ZAMKNIJ, nie konfiguruj.**

---

## 🔌 Urządzenia Zigbee (5 sztuk)

| friendly_name | IEEE | Typ | Pokój |
|---|---|---|---|
| `sensor_temp_wilgotnosc` | 0x00158d00091c29a4 | Aqara WSDCGQ11LM (temp/hum/press) | ? |
| `pir_kuchnia` | 0x00158d0008f1157e | Aqara PIR (ruch + lux) | Kuchnia |
| `pir_lazienka` | 0x00158d00083a59fc | Aqara PIR (ruch + lux) | Łazienka |
| `zarowka_kuchnia` | 0x00158d0007f83f96 | Żarówka Zigbee (color_temp) | Kuchnia |
| `zarowka_lazienka` | 0x54ef44100083189b | Żarówka Zigbee (color_temp) | Łazienka |

### Kluczowe encje w HA

**Światła:**
- `light.zarowka_kuchnia` – min 2702K, max 6535K, tylko color_temp
- `light.zarowka_lazienka` – j.w.

**PIR kuchnia:**
- `binary_sensor.pir_kuchnia_occupancy` – wykrywanie ruchu
- `sensor.pir_kuchnia_illuminance` – natężenie światła (lx)

**PIR łazienka:**
- `binary_sensor.pir_lazienka_occupancy` – wykrywanie ruchu
- `sensor.pir_lazienka_illuminance` – natężenie światła (lx)

**Temp/wilgotność:**
- `sensor.sensor_temp_wilgotnosc_temperature`
- `sensor.sensor_temp_wilgotnosc_humidity`
- `sensor.sensor_temp_wilgotnosc_pressure`

**Stan Z2M:**
- `binary_sensor.zigbee2mqtt_bridge_connection_state` – czy Z2M podłączone
- `switch.zigbee2mqtt_bridge_permit_join` – włącz/wyłącz parowanie
- `button.zigbee2mqtt_bridge_restart` – restart Z2M

**Pozostałe:**
- `binary_sensor.outdoor_pir_ruch` – zewnętrzny PIR (bateria 76%)
- Encje czajnika (`switch.czajnik_start`, `sensor.czajnik_current_temperature`, itp.)

---

## 🤖 Automatyzacje

### Łazienka
| ID | Nazwa | Trigger | Akcja |
|---|---|---|---|
| `riki_lazienka_swiatlo_on` | Łazienka - światło ON (ruch) | PIR occupancy → on | MQTT: `{"state":"ON","brightness":255,"color_temp":370}` |
| `riki_lazienka_swiatlo_off` | Łazienka - światło OFF (brak ruchu 1min) | PIR occupancy → off przez 1min | MQTT: `{"state":"OFF"}` |

### Kuchnia
| ID | Nazwa | Trigger | Warunki | Akcja |
|---|---|---|---|---|
| `riki_kuchnia_swiatlo_on` | Kuchnia - światło ON (ruch + ciemno) | PIR occupancy → on | illuminance < 100 **ORAZ** (po zachodzie **LUB** przed wschodem+30min) | MQTT: `{"state":"ON","brightness":255,"color_temp":370}` |
| `riki_kuchnia_swiatlo_off` | Kuchnia - światło OFF (brak ruchu 1min) | PIR off przez 1min | brak | MQTT: `{"state":"OFF"}` |

### Pozostałe automatyzacje
- `test_speech_panie` – test TTS na Google Hub przy zachodzie słońca
- `hub_dashboard` – castowanie dashboardu HA na Nest Hub
- `komunikat_z_hub` – test TTS przez Piper po starcie odtwarzania

**WAŻNE:** Automatyzacje kuchenne NIE używają natywnego `light.turn_on` HA – wysyłają **bezpośrednio MQTT payload** do Z2M. To oznacza, że nie ma opóźnień, ale też HA nie śledzi "kto włączył światło" tak dokładnie.

---

## 🔊 TTS / Google Nest Hub

- **Media player:** `media_player.google_hub`
- **TTS engine:** `tts.google_translate_pl_com`
- **Piper (lokalny):** `tts.piper` (voice: pl_PL-gosia-medium, port 10200)
- **Whisper (lokalny STT):** model small, język pl, port 10300

### Jak wysłać głos na głośnik z HA API:
```bash
TOKEN=$(grep LONG_TOKEN_HA ~/.openclaw/workspace/.env | cut -d= -f2)
curl -s -X POST -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"entity_id":"tts.google_translate_pl_com","media_player_entity_id":"media_player.google_hub","message":"Treść"}' \
  http://192.168.1.172:8123/api/services/tts/speak
```

---

## 🔧 Troubleshooting – najczęstsze problemy

### Z2M nie startuje / "Cannot open /dev/ttyUSB0"
1. Sprawdź czy dongle jest podłączony: `ls /dev/serial/by-id/ | grep Sonoff`
2. Sprawdź uprawnienia: `ls -la /dev/ttyUSB0`
3. Restart Z2M: `docker restart zigbee2mqtt`
4. Jeśli nadal fail – sprawdź czy ZHA w HA nie próbuje przejąć dongla

### Urządzenia nie odpowiadają / offline
1. Sprawdź `binary_sensor.zigbee2mqtt_bridge_connection_state`
2. Sprawdź logi Z2M: `docker logs zigbee2mqtt --tail 50`
3. Logi Z2M też w: `/home/mariusz/app/home-assistant-docker-compose/config/zigbee2mqtt/log/`
4. Jeśli bridge online ale urządzenie offline – może być poza zasięgiem (żarówki działają jak repeatery)

### Jak dodać nowe urządzenie Zigbee:
1. Włącz pairing: `switch.zigbee2mqtt_bridge_permit_join` → on (albo MQTT: `zigbee2mqtt/bridge/request/permit_join` payload `{"value":true,"time":254}`)
2. Zresetuj urządzenie (zwykle przytrzymaj przycisk ~5s aż mignie)
3. Urządzenie pojawi się w `configuration.yaml` Z2M i automatycznie w HA przez MQTT discovery

### HA niedostępne
- Sprawdź kontenery: `docker ps | grep home-assistant`
- Logi: `docker logs home-assistant --tail 100`
- Port 8123 działa lokalnie?

---

## ⚠️ ZASADY BEZPIECZEŃSTWA

- **NIE TYKAĆ / NIE WYŁĄCZAĆ gniazdka z serwerem** (stoi osobno)
- **NIE TYKAĆ / NIE WYŁĄCZAĆ gniazdka z routerem i modemem** (+ kącik video/TV)
- Używaj `trash` zamiast `rm`
- Nie uruchamiaj ZHA na tym samym donglu co Z2M

---

## 🗂️ Backup
- **Duplicati:** port 8200
- **Backup HA:** automatyczny, ostatni: 2026-08-05 03:03 UTC
- **Dane Z2M (ważne!):** `/home/mariusz/app/home-assistant-docker-compose/config/zigbee2mqtt/` – zawiera `database.db`, `state.json`, `coordinator_backup.json`

---

## 🧠 Podsumowanie dla przyszłego Rikiego

1. Wszystko działa w Dockerze na hoście mariusz-optiplex3050
2. Zigbee2MQTT obsługuje 5 urządzeń Aqara przez dongle Sonoff
3. Automatyzacje światła: łazienka prosta (PIR→ON, brak ruchu 1min→OFF), kuchnia z warunkami (tylko gdy ciemno)
4. HA API działa na `http://192.168.1.172:8123/api/` z tokenem z `.env`
5. Jak coś nie działa – czytaj sekcję Troubleshooting wyżej
6. Gniazdka z serwerem i routerem są święte – nie ruszaj