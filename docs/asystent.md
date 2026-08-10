1. Pełnoprawny, lokalny satelita głosowy (Voice Assistant / Wyoming Protocol)
   Skoro baza ma świetny mikrofon PDM i głośnik, a wersja z "-CAM" ma też procesor i Wi-Fi, idealnym zastosowaniem jest zrobienie z tego lokalnego terminala głosowego do Home Assistanta (zamiast kupować komercyjne głośniki).

Jak to działa: Instalujesz na tym ESPHome (tak, ESPHome obsługuje zarówno audio z bazy Echo, jak i podstawowe funkcje ESP32-S3). W HA konfigurujesz integrację Wyoming Protocol oraz * Whisper / Piper* (lokalne rozpoznawanie mowy i syntezę).

Efekt: Masz na biurku lub ścianie małą "pchełkę", do której mówisz np. "Włącz światło w salonie", a ona lokalnie (bez wysyłania danych do chmury) przetwarza komendę i odpowiada Ci głosem przez głośnik z bazy.

2. Dyskretna kamera bezpieczeństwa z detekcją ruchu i powiadomieniami (ESP32-CAM Stream)
   Moduł S3R-CAM ma wbudowaną kamerę. Zamiast męczyć się z UIFlow, w ESPHome stawia się to w kilka linijek jako strumień wideo.

Jak to działa: Kamera udostępnia w Home Assistant płynny stream RTSP/MJPEG oraz encję detekcji ruchu (np. opartej na wbudowanych algorytmach ESP32 lub prostym snapshocie).

Efekt: Możesz postawić urządzenie w korytarzu, w garażu albo jako podgląd biurka. W HA ustawiasz automatyzację: gdy wykryje ruch, wyślij zdjęcie na mój telefon przez aplikację Home Assistant albo wrzuć podgląd na główny pulpit (Dashboard).

3. Inteligentny wideodomofon / Interkom biurkowy lub pokoju dziecięcego
   Połączenie kamery, mikrofonu i głośnika w jednej obudowie otwiera drogę do stworzenia dwukierunkowego interkomu.

Jak to działa: W ESPHome konfigurujesz strumień wideo z kamery oraz dwukierunkowy przesył audio (mikrofon + głośnik jako odtwarzacz multimedialny w HA).

Efekt: Wchodzisz w aplikację Home Assistant na telefonie (będąc nawet poza domem) – widzisz obraz z kamery, słyszysz co dzieje się w pomieszczeniu przez mikrofon bazy Echo, a jak naciśniesz przycisk mikrofonu w telefonie, możesz coś powiedzieć, a Twój głos poleci z głośnika kostki.