# Atom CAM Voice — diagnostyka i plan naprawczy

Data: 2026-08-10. Urządzenie: M5Stack AtomS3R-CAM + Atomic Echo Base, jako satelita głosowy Home Assistant.
Config: `config/esphome/atom-voice.yaml`. Cel: żeby "Ok Nabu" + polecenie faktycznie działało end-to-end.

## Część 1 — Co wiem

### Potwierdzone bezpośrednio (fakty z logów/API, nie zgadywanie)

- Firmware `atom-voice.yaml` skompilowany 2026-08-10 00:08:09, wgrany na urządzenie ok. 00:14.
- `LONG_TOKEN_HA` z `.env` działa — HA API odpowiada 200 OK.
- Urządzenie widoczne w HA, wszystkie encje z configu istnieją; sensory BMI270 (IMU) mają żywe,
  zmieniające się wartości — sam sprzęt i WiFi/API działają.
- **Błąd I2S**: `i2s_audio.speaker` w nieskończonej pętli:
  ```
  [E][i2s_audio.speaker.std:401]: Parent bus is busy
  [E][i2s_audio.speaker:115]: Driver failed to start; retrying in 1 second
  ```
  Non-stop od bootu, potwierdzone i w logach urządzenia (`esphome logs`), i w logach HA (mirror
  przez `homeassistant.components.esphome.manager`).
- Podczas realnej sesji `voice_assistant` (13:23:14) wystąpił błąd
  `[E][voice_assistant:988]: Cannot receive audio, buffer is full` ~30x w niecałą sekundę.
- W logach HA istnieją **dwa różne tagi nazw urządzenia** dla tego samego IP `192.168.1.62`:
  `atom-cam` i `Atom S3 Recovery`.
- W oknie 14:10–14:38:13 cała aktywność (5571 linii) szła pod tagiem `Atom S3 Recovery`, zero pod
  `atom-cam` — wpis `atom-cam` wygląda na rozłączony od rana (ostatni zanotowany disconnect 09:22).
  Logi urywają się całkowicie po 14:38:13 (moment podłączenia mojej sesji `esphome logs`) —
  **niewyjaśnione, nie zbadane dalej**.
- `assist_satellite.salon_atom_cam_voice_urzadzenie_asystenta_glosowego` miał w jednym odczycie
  `supported_features: 0` — sprawdzone raz przez API, nie zweryfikowane ponownie później.
- Test na żywo: użytkownik dwukrotnie powiedział "Ok Nabu" + polecenie w oknie przechwytywania
  logów (~52–60s każde) — **zero linii** dot. `wake`/`micro_wake_word`/`voice_assistant` w logach
  urządzenia w tym czasie.
- Użytkownik potwierdził: sygnał dźwiękowy słyszany po "Ok Nabu" pochodzi z **Google Nest**
  (osobne urządzenie w domu), nie z Atom CAM. Atom CAM naprawdę nie reaguje na frazę.

### Niepotwierdzone hipotezy (jasno oznaczone jako niepewne — to jest miejsce na weryfikację)

- Że trigger `on_client_connected` (w bloku `voice_assistant:`) nigdy się nie odpala. Nie da się
  tego zobaczyć wprost w logach, bo ten trigger nie ma `logger.log` w configu — to wniosek
  **pośredni**, wywnioskowany z całkowitego braku aktywności `micro_wake_word`.
- Że usunięcie zdublowanej integracji `Atom S3 Recovery` naprawi `supported_features`/nasłuch.
  To korelacja czasowa, **nie potwierdzona przyczynowość**.
- Przyczyna błędu I2S "Parent bus is busy": przypuszczenie — współdzielenie `i2s_audio_bus`
  (wspólne `i2s_lrclk_pin: GPIO6` / `i2s_bclk_pin: GPIO8`) między mikrofonem (RX) a głośnikiem (TX).
  **Nie zweryfikowane** wprost o oficjalną dokumentację ESPHome/M5Stack dla tej płytki.
- Czy fizyczny przycisk (GPIO41, z configu ma omijać wake word i wołać `voice_assistant.start`
  bezpośrednio) w ogóle działa — **nigdy nie testowany**.
- Czy urwanie się logów po 14:38:13 to crash/watchdog reset urządzenia, zawieszenie połączenia
  API, czy coś innego — **nie zbadane**.

## Część 2 — Co zrobiłem w tej sesji

1. Sprzątanie `config/esphome/`: usunięcie duplikatu `firmware.factory.bin` (identyczny bajt
   w bajt z kopią w `build/`), przestarzałego `esp32-s3.yaml` (zastąpiony przez `atom-voice.yaml`,
   tracked w nested git repo więc odzyskiwalny), starych logów `.esphome/dashboard-jobs/*.log`.
2. Weryfikacja `LONG_TOKEN_HA` w `.env` (bez ujawniania wartości) — test połączenia z HA API.
3. Odczyt stanu encji urządzenia przez HA API (`assist_satellite`, sensory BMI270, switche).
4. Dwie sesje przechwytywania logów urządzenia na żywo (`docker exec esphome esphome logs
   /config/atom-voice.yaml --device atom-cam.local`) w trakcie prób wywołania "Ok Nabu" przez
   użytkownika.
5. Analiza logów HA (`docker logs home-assistant`) z różnych okien czasowych — filtrowanie spamu
   I2S, wyszukiwanie zdarzeń `wake` / `nabu` / `voice_assistant`.
6. Identyfikacja dwóch odrębnych wpisów integracji ESPHome dla tego samego fizycznego urządzenia
   w logach HA (`atom-cam` vs `Atom S3 Recovery`).
7. Potwierdzenie z użytkownikiem rzeczywistego źródła słyszanego sygnału dźwiękowego (Google Nest).

## Aktualizacja 2026-08-10 (druga sesja tego samego dnia) — status po poprawce I2S

**Zmiany wprowadzone w `atom-voice.yaml`** (skompilowane i wgrane przez OTA, `config_hash=0x9764ab97`,
build 15:41:31):
- `speaker:` → jawny `timeout: 500ms`.
- `micro_wake_word: on_wake_word_detected:` → dodane `micro_wake_word.stop:` przed `voice_assistant.start:`.
- `voice_assistant:` → dodane `on_tts_start: microphone.stop_capture:` i `on_tts_end: delay 600ms +
  microphone.capture:`.

**Wynik testu w spoczynku** (urządzenie bezczynne, 15s logów): zero błędów I2S — wcześniejsza
nieskończona pętla `Parent bus is busy` zniknęła. **Mylące** — jak się okazało w realnym teście,
błąd wraca w innych warunkach (patrz niżej).

**Wynik realnego testu "Ok Nabu"** (potwierdzony w logach HA, timestampy 15:54:xx):
1. VAD + STT **zadziałały poprawnie** — rozpoznane: `"Jaka jest pogoda?"` (SUCCESS).
2. Conversation agent wygenerował odpowiedź, pipeline się zakończył.
3. **Przy próbie odtworzenia odpowiedzi (TTS) błąd `Parent bus is busy` wraca** — poprawka
   `on_tts_start: microphone.stop_capture` nie wystarczyła w realnej sesji.
4. Nastąpiła seria 161x `[E][voice_assistant:988]: Cannot receive audio, buffer is full`, po czym
   błąd I2S wrócił do starej, nieskończonej pętli co ~1s.
5. **Wniosek**: cały łańcuch wake word → STT → intencja **działa**. Blokuje wyłącznie faza
   odtwarzania odpowiedzi (TTS) — węższy problem niż wcześniej sądzono, ale wciąż nierozwiązany.

**Sprostowanie błędnej hipotezy o "zdublowanej integracji"**: sprawdzone przez API
(`/api/config/config_entries/entry`) — **jest tylko JEDEN wpis integracji ESPHome** ("Atom S3
Recovery", entry_id `01KZFPCWZ13REQT8ZXCC1P6VMZ`), nie dwa. Przeładowanie tego wpisu (`reload`)
nie zmieniło `supported_features: 0` — ten atrybut prawdopodobnie **nigdy nie był istotną
poszlaką** (dla encji `assist_satellite` może być normalnie 0, niezwiązane z działaniem wake worda).
Cała wcześniejsza teoria "duplikat integracji blokuje nasłuch" — **obalona faktami**, nie
potwierdzona.

**Dodatkowa obserwacja użytkownika**: przy jednej z prób głośnik Atom CAM wydał dźwięk przypominający
mowę, ale zniekształcony/szum — zgodne z błędem I2S (przerwany/niestabilny strumień do DAC).

**Test kontrolny — głośnik Bluetooth (Sony SRS-XB10) podłączony do hosta**:
- Sparowany i połączony przez `bluetoothctl` (`bluez_sink.FC_A8_9A_7A_03_3B.a2dp_sink`).
- Wygenerowano próbkę głosu przez `tts.piper` (HA REST API `/api/tts_get_url`), odtworzone przez
  `cvlc` na tym sinku — **użytkownik potwierdził czysty, poprawny dźwięk**.
- **Wniosek**: silnik TTS (Piper, głos `pl_PL-gosia-medium`) działa poprawnie — problem jest
  wyłącznie w ścieżce I2S/DAC samego Atom CAM, nie w generowaniu mowy.

**Otwarty, nierozwiązany problem**: dlaczego `on_tts_start: microphone.stop_capture:` nie
zwalnia magistrali I2S na czas, skoro w spoczynku (bez sesji) błąd nie występuje. Hipotezy do
zbadania: (a) `microphone.stop_capture` zatrzymuje pobieranie danych programowo, ale nie zwalnia
faktycznie sterownika I2S/peryferium; (b) coś w `voice_assistant` wewnętrznie wznawia mikrofon
zanim głośnik zdąży przejąć magistralę; (c) `micro_wake_word.stop:` w `on_wake_word_detected` nie
jest wystarczające, bo `stop_after_detection: true` (domyślne) już to robi, więc realny konflikt
dzieje się gdzie indziej w cyklu życia sesji.

## Aktualizacja 2026-08-10 (trzecia sesja tego samego dnia) — poprawka `on_stt_end`, częściowy sukces

**Diagnoza czemu `on_tts_start` nie wystarczyło**: z dokumentacji ESPHome (kolejność triggerów
`voice_assistant`) wynika, że `on_tts_start` odpala się **tuż przed** samym odtwarzaniem — w
logach widać, że próba startu głośnika następowała ~7ms po zakończeniu STT, czyli praktycznie
natychmiast, zanim automatyzacja `on_tts_start` zdążyła cokolwiek zrobić. Właściwy hook to
**`on_stt_end`** — odpala się od razu po rozpoznaniu tekstu, dając ~1-2s zapasu (czas
przetwarzania intencji) na zwolnienie magistrali I2S.

**Zmiana**: `on_tts_start: microphone.stop_capture:` → przeniesione na `on_stt_end:` (ten sam
`on_tts_end: delay 600ms + microphone.capture:` zostaje). Skompilowane i wgrane przez OTA
(`config_hash=0x1ee6bf40`, build 16:28:17).

**Wynik testu — TRZY próby "Ok Nabu" z rzędu**:
1. "Jak mi słyszysz? Dobrze?" (17:00:06) — pipeline OK, **brak błędu I2S zaraz po** ✅
2. "Kto da jest godzina?" (17:00:25, STT błędnie zrozumiał "która godzina") — pipeline OK,
   **brak błędu I2S zaraz po** ✅ — użytkownik potwierdził słyszalną (zniekształconą) odpowiedź
   zawierającą "17" (godzina 17:xx) — **pierwszy realny, częściowy sukces odtwarzania**.
3. "A jaka jest pogoda?" (17:00:41) — pipeline OK, ale **zaraz potem urządzenie wpadło w trwałą,
   nieprzerwaną pętlę `Parent bus is busy`**, trwającą >90s bez samoczynnego powrotu do normy.

**Wniosek**: poprawka `on_stt_end` **realnie pomaga** — pierwsze próby po reflashu przechodzą
bez błędu I2S. Ale problem **kumuluje się z każdą kolejną sesją** i po kilku użyciach urządzenie
utyka na stałe (nie wraca samo, wymaga restartu/reflashu). To sugeruje jakiś zasób, który nie
jest w pełni zwalniany/resetowany między sesjami (nie tylko kwestia timingu pojedynczej sesji).

**Recovery**: urządzenie zdalnie zrestartowane przez ponowny OTA upload tego samego firmware'u
(brak dostępnej encji `button.restart` w HA — nie została utworzona/jest disabled). Po restarcie:
`assist_satellite` = `idle`, zero błędów I2S.

**Dźwięk nadal zniekształcony** (nie czysta mowa) nawet gdy "przechodzi" — to osobna, jeszcze
nierozwiązana kwestia jakości audio, niezależna od tego czy magistrala się w ogóle zwalnia.

**Otwarte pytanie**: co dokładnie kumuluje się między sesjami i powoduje trwałe zawieszenie po
kilku próbach z rzędu — może niedomknięty bufor/handle po stronie ESP-IDF I2S driver, który nie
jest w pełni zwalniany przy `microphone.stop_capture`/`speaker` timeout.

## Kryterium akceptacji (od użytkownika)

Mówię **"Ok Nabu"**, potem realne pytanie/polecenie (np. "która godzina", "ustaw timer na
15 minut"), i **Atom CAM na głos odpowiada poprawnie** (np. "ustawione") — nie Google Nest,
nie cisza, nie błąd. Kilka takich wymian z rzędu, żeby mieć pewność że to nie przypadek.
To jedyne, co się liczy — logi, `supported_features`, brak błędów I2S to tylko poszlaki po
drodze, nie cel sam w sobie.

## Część 3 — Plan naprawczy

Kolejność: od najprostszej/odwracalnej zmiany, przez test diagnostyczny bez ryzyka, do zmiany
w firmware wymagającej rekompilacji i reflashu.

1. **[HA UI, ręcznie]** Usunąć zdublowany wpis integracji ESPHome "Atom S3 Recovery"
   (Ustawienia → Urządzenia i usługi → ESPHome), zostawić tylko "atom-cam".
   **Weryfikacja**: ponownie odczytać `supported_features` encji `assist_satellite` przez API —
   sprawdzić, czy zmienił się z `0` na wartość niezerową.

2. **[Test diagnostyczny, zero zmian w kodzie]** Wcisnąć fizyczny przycisk na urządzeniu
   (GPIO41) — wg configu omija `micro_wake_word` i wywołuje `voice_assistant.start` bezpośrednio.
   **Cel**: sprawdzić, czy reszta pipeline'u (STT, rozpoznanie intencji, próba TTS mimo zepsutego
   głośnika) w ogóle działa — odizolować problem "wake word" od problemu "cały pipeline".
   Przechwycić logi urządzenia + HA w tym oknie.

3. **[Zmiana w firmware, wymaga rekompilacji + reflashu]** Naprawić konflikt I2S mikrofon/głośnik
   w `atom-voice.yaml` — obecnie oba komponenty dzielą `i2s_audio_bus`, co koreluje z
   nieskończoną pętlą błędów na głośniku. **Przed zmianą**: zweryfikować z oficjalnym przykładem
   M5Stack dla AtomS3R + Echo Base (`external_components:
   github://m5stack/esphome-yaml/components@main`), czy zalecany jest pojedynczy bus w trybie
   duplex, czy dwa niezależne `i2s_audio:` bus-y.

4. Po krokach 1–3: powtórzyć test "Ok Nabu" + polecenie z przechwytywaniem logów, potwierdzić
   pełny łańcuch: wykrycie słowa → STT → intencja → (jeśli krok 3 zrobiony) odpowiedź głosowa.

### Otwarte pytania — do oceny przez recenzenta

- Czy korelacja "zdublowana integracja → `supported_features=0`" jest wiarygodna, czy to dwa
  niezależne zjawiska wymagające osobnej diagnozy?
- Czy proponowane rozwiązanie I2S (rozdzielenie na dwa bus-y) jest technicznie poprawne dla
  ES8311 + PI4IOE5V6408 na tej konkretnej płytce, czy jest inne, prostsze rozwiązanie (np. tryb
  duplex na jednym buсie skonfigurowany inaczej)?
- Czy fakt, że logi urywają się całkowicie po 14:38:13, nie wskazuje na osobny, poważniejszy
  problem (np. crash/watchdog reset), który warto zdiagnozować **przed** krokami 1–3, żeby nie
  naprawiać objawów zamiast przyczyny?
