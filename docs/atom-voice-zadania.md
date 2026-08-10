# Zadania dla Sonneta — asystent głosowy AtomS3R-CAM

Każde zadanie jest **samodzielne**. Wklejasz jeden blok do nowej rozmowy z Sonnetem i tyle.
Rób po kolei. Nie przeskakuj. Jak zadanie nie przechodzi „SPRAWDŹ" — nie idź dalej.

Pliki: `atom-voice.yaml` (konfiguracja), `atom-voice-plan.md` (pełne szczegóły, jak coś nie gra).

---

## ZADANIE 1 — przygotowanie kontenerów

```
Mam Home Assistant w Dockerze. Kontenery wyoming-piper i wyoming-whisper
mają user: "${LOCAL_USER}" i wolumeny ./wyoming-data/piper oraz
./wyoming-data/whisper.

1. Pokaż mi komendy, które utworzą te katalogi i nadadzą im właściciela
   zgodnego z LOCAL_USER z pliku .env.
2. Do serwisu wyoming-whisper dodaj do command parametry: --beam-size 1
3. Usuń kontener wyoming-openwakeword z docker-compose.yml oraz jego wpis
   z depends_on w serwisie homeassistant.
4. Zrestartuj stack.

Powiedz mi dokładnie, co mam wpisać w terminalu.
```

**SPRAWDŹ:** W Home Assistant → Ustawienia → Urządzenia i usługi widzisz Wyoming Protocol z Whisperem i Piperem.

---

## ZADANIE 2 — secrets

```
Mam plik ESPHome atom-voice.yaml, który używa !secret dla:
wifi_ssid, wifi_password, api_key, ota_password.

Mam też stary działający plik esp32-s3.yaml dla tego samego urządzenia.

Pomóż mi utworzyć secrets.yaml. WAŻNE: api_key musi być skopiowany
ze starego esp32-s3.yaml (albo z istniejącego secrets.yaml), bo inaczej
Home Assistant potraktuje urządzenie jako nowe i stracę encje.

Pokaż mi, gdzie tego klucza szukać.
```

**SPRAWDŹ:** `secrets.yaml` istnieje i ma 4 wpisy.

---

## ZADANIE 3 — kompilacja i wgranie

```
Mam plik ESPHome atom-voice.yaml dla urządzenia M5Stack AtomS3R-CAM
+ Atomic Echo Base. Urządzenie ma już ESPHome 2026.7.4, nazywa się
atom-cam, IP 192.168.1.62. Nazwa w nowym pliku jest ta sama, więc OTA
powinno zadziałać.

Przeprowadź mnie przez kompilację i wgranie przez OTA.

UWAGA na jeden znany problem: poprzedni build miał partycję aplikacji
1.75 MB. W nowym pliku jest flash_size: 8MB, ale partycje bywają
cache'owane. Jeśli kompilacja padnie na "does not fit" albo
"app partition too small" — trzeba usunąć katalog .esphome/build/atom-cam
i zbudować od zera.
```

**SPRAWDŹ:** Kompilacja kończy się `Successfully compiled` i wgranie przechodzi.

---

## ZADANIE 4 — czy kodek dźwięku żyje

```
Wgrałem nowy firmware ESPHome na M5Stack AtomS3R-CAM z modułem
Atomic Echo Base. Chcę sprawdzić, czy układ dźwiękowy ES8311
jest wykrywany na magistrali I2C.

Pomóż mi odczytać logi z urządzenia i znaleźć linię o skanowaniu I2C.
Szukam potwierdzenia, że znaleziono urządzenie pod adresem 0x18.

Jeśli go nie ma — powiedz mi, co sprawdzić.
```

**SPRAWDŹ:** W logach jest `Found device at 0x18`.

> To jest **punkt bez odwrotu**. Jeśli 0x18 się nie pojawia, dalsze kroki nie mają sensu — problem jest sprzętowy albo w pinach. Wróć do `atom-voice-plan.md`, sekcja 10.

---

## ZADANIE 5 — integracja OVHcloud

```
Chcę podłączyć Home Assistant do OVHcloud AI Endpoints jako agenta
konwersacji (do asystenta głosowego).

Home Assistant ma natywną integrację "ovhcloud_ai_endpoints" — nie
potrzebuję HACS.

Przeprowadź mnie przez:
1. Wygenerowanie klucza API w panelu OVHcloud
2. Dodanie integracji w Home Assistant
3. Dodanie conversation agent (subentry) z modelem
   Mistral-Small-3.2-24B-Instruct-2506
4. Włączenie opcji "Control Home Assistant"

W polu Instructions wklej to:

Jesteś asystentem domowym. Odpowiadasz wyłącznie po polsku.
Odpowiedzi maksymalnie krótkie — to jest interfejs głosowy,
użytkownik słucha, nie czyta.
Nie powtarzaj polecenia użytkownika, nie komentuj wykonania.
Jeśli oczekujesz odpowiedzi ode mnie, zakończ ostatnie zdanie pytaniem.
```

**SPRAWDŹ:** W Ustawienia → Głos możesz napisać do agenta tekstem i odpowiada po polsku.

---

## ZADANIE 6 — pipeline głosowy

```
W Home Assistant chcę skonfigurować asystenta głosowego (Assist pipeline).

Ustawienia:
- Speech-to-text: faster-whisper, język polski
- Text-to-speech: Piper, głos pl_PL-gosia-medium
- Agent konwersacji: OVHcloud AI Endpoints
- Wake word: NIE ustawiać (robi to samo urządzenie ESP32)

Przeprowadź mnie przez to i pokaż, jak przypisać ten pipeline
do urządzenia ESPHome o nazwie atom-cam.
```

**SPRAWDŹ:** Pipeline istnieje i jest przypisany do `atom-cam`.

---

## ZADANIE 7 — pierwszy test dźwięku

```
Mam asystenta głosowego na ESPHome (urządzenie atom-cam, M5Stack
AtomS3R-CAM + Atomic Echo Base). Chcę przetestować, czy działa
mikrofon i głośnik.

W konfiguracji jest przycisk na GPIO41, który uruchamia pipeline
głosowy bez słowa wybudzającego — to celowo, do testów.

Przeprowadź mnie przez dwa testy:
1. Naciśnięcie bocznego przycisku urządzenia i powiedzenie komendy
   (testuje mikrofon + rozpoznawanie mowy + odpowiedź + głośnik)
2. Wywołanie usługi assist_satellite.announce z Narzędzi deweloperskich
   (testuje sam głośnik)

Jeśli słychać zniekształcony dźwięk (za szybki, "chipmunk") albo ciszę
— pomóż zdiagnozować.
```

**SPRAWDŹ:** Słyszysz odpowiedź z głośniczka.

---

## ZADANIE 8 — słowo wybudzające

```
Mam asystenta głosowego ESPHome z micro_wake_word i modelem okay_nabu.
Chcę sprawdzić, czy wykrywanie słowa wybudzającego działa.

Powiem "Okay Nabu" i sprawdzę reakcję. Pomóż mi:
1. Podglądać logi urządzenia na żywo, żeby zobaczyć moment wykrycia
2. Zdiagnozować, jeśli nie reaguje

Wiem, że nie ma polskich modeli słowa wybudzającego — na razie
zostaję przy angielskim "Okay Nabu", reszta komendy jest po polsku.
```

**SPRAWDŹ:** „Okay Nabu, włącz światło w salonie" → światło się zapala.

---

## ZADANIE 9 — rozmowa ciągła

```
Mam asystenta głosowego w Home Assistant z agentem LLM (OVHcloud
AI Endpoints). Chcę, żeby po odpowiedzi asystenta mógł zadać kolejne
pytanie BEZ powtarzania słowa wybudzającego.

Wiem, że Home Assistant włącza flagę continue_conversation, gdy
odpowiedź agenta kończy się znakiem zapytania. Mam już odpowiednią
instrukcję w system prompcie agenta.

Pomóż mi:
1. Włączyć debugowanie pipeline w Home Assistant
2. Sprawdzić w debugu, czy pojawia się continue_conversation: true
3. Zdiagnozować, jeśli zawsze jest false
```

**SPRAWDŹ:** Zadajesz pytanie, asystent dopytuje, odpowiadasz bez „Okay Nabu".

---

## POTEM (opcjonalnie, jak wszystko gra)

- Przywrócić IMU i IR ze starego `esp32-s3.yaml` (przy IR dodaj `non_blocking: true`)
- Wytrenować polskie słowo wybudzające
- Kamera

---

## Jeśli coś się posypie

Pełne szczegóły, uzasadnienia i lista rzeczy niepewnych są w `atom-voice-plan.md`.
Sekcja 10 to lista tego, co może nie zadziałać i dlaczego.
