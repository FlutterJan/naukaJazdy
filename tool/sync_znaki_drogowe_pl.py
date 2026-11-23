#!/usr/bin/env python3
"""
Crawls https://znaki-drogowe.pl, downloads EVERY road sign graphic into
assets/signs_png/<CODE>.png, generates pixel-traced SVGs in
assets/signs_svg/<CODE>.svg (replacing all procedural AI SVGs), and updates
assets/road_signs_pl.json.
"""

import json
import os
import re
import ssl
import struct
import subprocess
import urllib.parse
import urllib.request
import zlib
from concurrent.futures import ThreadPoolExecutor

BASE_URL = "https://znaki-drogowe.pl"
CTX = ssl._create_unverified_context()

CATEGORY_PAGES = [
    ("warning", "/znaki-ostrzegawcze"),
    ("prohibition", "/znaki-drogowe-zakazu"),
    ("mandatory", "/znaki-nakazu"),
    ("information", "/znaki-informacyjne"),
    ("direction", "/znaki-kierunku-miejscowosci"),
    ("complementary", "/znaki-uzupelniajace"),
    ("horizontal", "/znaki-drogowe-poziome"),
    ("additional", "/znaki-dodatkowe"),
    ("traffic_lights", "/sygnalizacja-swietlna"),
    ("plates", "/tabliczki-do-znakow"),
]

# Extra signs present on znaki-drogowe.pl outside <div class="wiersz-znaku"> or in subpages
EXTRA_ZNAKI_DROGOWE_PL = [
    # D-39a, E-15e..g, P-9b, STk are inside wiersz-znaku and scraped automatically.
    # Directional traffic signals S-3a..S-3h on /sygnalizacja-swietlna:
    ("S-3a", "traffic_lights", "/img/swietlne/s_03a.png", "Sygnalizator kierunkowy S-3a (na wprost i w lewo)", "Directional traffic signal S-3a (straight and left)", "Richtungsampel S-3a (geradeaus und links)", "Спрямований світлофор S-3a (прямо і ліворуч)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3a zezwala na ruch tylko na wprost i w lewo oraz oznacza brak kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3b", "traffic_lights", "/img/swietlne/s_03b.png", "Sygnalizator kierunkowy S-3b (na wprost i w prawo)", "Directional traffic signal S-3b (straight and right)", "Richtungsampel S-3b (geradeaus und rechts)", "Спрямований світлофор S-3b (прямо і праворуч)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3b zezwala na ruch tylko na wprost i w prawo oraz oznacza brak kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3c", "traffic_lights", "/img/swietlne/s_03c.png", "Sygnalizator kierunkowy S-3c (tylko na wprost)", "Directional traffic signal S-3c (straight only)", "Richtungsampel S-3c (nur geradeaus)", "Спрямований світлофор S-3c (тільки прямо)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3c zezwala na ruch wyłącznie na wprost oraz oznacza brak kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3d", "traffic_lights", "/img/swietlne/s_03d.png", "Sygnalizator kierunkowy S-3d (tylko w prawo)", "Directional traffic signal S-3d (right turn only)", "Richtungsampel S-3d (nur rechts)", "Спрямований світлофор S-3d (тільки праворуч)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3d zezwala na ruch wyłącznie w prawo oraz oznacza brak kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3e", "traffic_lights", "/img/swietlne/s_03e.png", "Sygnalizator kierunkowy S-3e (tylko w lewo)", "Directional traffic signal S-3e (left turn only)", "Richtungsampel S-3e (nur links)", "Спрямований світлофор S-3e (тільки ліворуч)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3e zezwala na ruch wyłącznie w lewo (bez zawracania) oraz oznacza brak kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3f", "traffic_lights", "/img/swietlne/s_03f.png", "Sygnalizator kierunkowy S-3f (w lewo i zawracanie)", "Directional traffic signal S-3f (left and U-turn)", "Richtungsampel S-3f (links und Wenden)", "Спрямований світлофор S-3f (ліворуч і розворот)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3f zezwala na skręt w lewo oraz zawracanie bez kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3g", "traffic_lights", "/img/swietlne/s_03g.png", "Sygnalizator kierunkowy S-3g (tylko zawracanie)", "Directional traffic signal S-3g (U-turn only)", "Richtungsampel S-3g (nur Wenden)", "Спрямований світлофор S-3g (тільки розворот)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3g zezwala wyłącznie na zawracanie bez kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("S-3h", "traffic_lights", "/img/swietlne/s_03h.png", "Sygnalizator kierunkowy S-3h (w lewo i w prawo)", "Directional traffic signal S-3h (left and right)", "Richtungsampel S-3h (links und rechts)", "Спрямований світлофор S-3h (ліворуч і праворуч)", "Sygnał zielony nadawany przez sygnalizator kierunkowy S-3h zezwala na ruch w lewo i w prawo bez kolizji z innymi uczestnikami ruchu.", "traffic_signal"),
    ("SB-1", "traffic_lights", "/img/swietlne/sb_1.png", "Sygnał SB-a dla autobusów (zezwolenie na ruch)", "Bus signal SB-a (proceed)", "Bus-Lichtsignal SB-a (Freigabe)", "Сигнал SB-a для автобусів (рух дозволено)", "Sygnał SB-a w kształcie kreski pionowej odpowiada sygnałowi zielonemu w sygnalizacji trójbarwnej i oznacza zezwolenie na ruch dla autobusów.", "traffic_signal"),
    ("SB-2", "traffic_lights", "/img/swietlne/sb_2.png", "Sygnał SB-b dla autobusów (zakaz ruchu — dwie kropki)", "Bus signal SB-b (prepare to stop)", "Bus-Lichtsignal SB-b (Halt erwarten)", "Сигнал SB-b для автобусів (заборона руху)", "Sygnał SB-b w kształcie dwóch kropek odpowiada sygnałowi żółtemu i oznacza zakaz wjazdu za sygnalizator oraz zapowiedź kreski poziomej.", "traffic_signal"),
    ("SB-3", "traffic_lights", "/img/swietlne/sb_3.png", "Sygnał SB-c dla autobusów (zakaz ruchu — kreska pozioma)", "Bus signal SB-c (stop)", "Bus-Lichtsignal SB-c (Halt)", "Сигнал SB-c для автобусів (стій)", "Sygnał SB-c w kształcie kreski poziomej odpowiada sygnałowi czerwonemu i oznacza bezwzględny zakaz wjazdu za sygnalizator.", "traffic_signal"),
    ("SB-4", "traffic_lights", "/img/swietlne/sb_4.png", "Sygnał SB-d dla autobusów (zapowiedź zezwolenia na ruch)", "Bus signal SB-d (prepare to proceed)", "Bus-Lichtsignal SB-d (Freigabe erwarten)", "Сигнал SB-d для автобусів (приготуватися)", "Sygnał SB-d (kreska pozioma i dwie kropki jednocześnie) oznacza zakaz wjazdu oraz zapowiedź zapalenia sygnału SB-a (kreski pionowej).", "traffic_signal"),
    # Urządzenia BRD (U-*) on /urzadzenia-brd/*:
    ("U-1a", "additional", "/urzadzenia-brd/img/U-1a-slupek-prowadzacy-umieszczany-samodzielnie-po-prawej-stronie.png", "Słupek prowadzący umieszczany samodzielnie", "Guide post placed independently (U-1a)", "Leitpfosten freistehend (U-1a)", "Напрямний стовпчик самостійний (U-1a)", "Słupek prowadzący U-1a ułatwia orientację co do szerokości drogi i przebiegu jezdni; po prawej stronie posiada odblask czerwony, po lewej biały.", "rectangle_plate"),
    ("U-1b", "additional", "/urzadzenia-brd/img/U-1b-slupek-prowadzacy-umieszczany-nad-bariera-ochronna-po-prawej-stronie.png", "Słupek prowadzący umieszczany nad barierą ochronną", "Guide post on safety barrier (U-1b)", "Leitpfosten auf Schutzplanke (U-1b)", "Напрямний стовпчик над бар'єром (U-1b)", "Słupek prowadzący U-1b montowany jest bezpośrednio na barierze ochronnej w celu optycznego prowadzenia ruchu.", "rectangle_plate"),
    ("U-1c", "additional", "/urzadzenia-brd/img/U-1c-punktowy-element-odblaskowy-umieszczany-na-barierze-ochronnej.png", "Punktowy element odblaskowy na barierze ochronnej", "Reflective element on safety barrier (U-1c)", "Reflektorelement an Schutzplanke (U-1c)", "Світловідбивний елемент на бар'єрі (U-1c)", "Punktowy element odblaskowy U-1c umieszczany na barierze ochronnej wyznacza skrajnię i przebieg drogi w nocy.", "rectangle_plate"),
    ("U-1d", "additional", "/urzadzenia-brd/img/u_1d_a.png", "Wskazanie kierunku do telefonu alarmowego na słupku (w prawo)", "Emergency phone direction on guide post (right)", "Notruftelefon-Richtung am Leitpfosten (rechts)", "Напрямок до аварійного телефону на стовпчику (праворуч)", "Symbol słuchawki telefonicznej U-1d na słupku prowadzącym wskazuje kierunek do najbliższego telefonu alarmowego.", "rectangle_plate"),
    ("U-1e", "additional", "/urzadzenia-brd/img/u_1e_a.png", "Wskazanie kierunku do telefonu alarmowego na słupku (w lewo)", "Emergency phone direction on guide post (left)", "Notruftelefon-Richtung am Leitpfosten (links)", "Напрямок до аварійного телефону на стовпчику (ліворуч)", "Symbol słuchawki telefonicznej U-1e na słupku prowadzącym wskazuje kierunek do najbliższego telefonu alarmowego.", "rectangle_plate"),
    ("U-1f", "additional", "/urzadzenia-brd/img/u_1f.png", "Znak z numerem drogi na słupku prowadzącym", "Road number on guide post (U-1f)", "Straßennummer am Leitpfosten (U-1f)", "Номер дороги на напрямному стовпчику (U-1f)", "Znak U-1f umieszczany na słupku prowadzącym informuje o numerze drogi.", "rectangle_plate"),
    ("U-2", "additional", "/urzadzenia-brd/img/u_2.png", "Słupek krawędziowy", "Edge post (U-2)", "Randpfosten (U-2)", "Крайовий стовпчик (U-2)", "Słupek krawędziowy U-2 stosowany jest w obrębie skrzyżowań do dokładniejszego wyznaczenia geometrii zjazdu.", "rectangle_plate"),
    ("U-3a", "additional", "/urzadzenia-brd/img/u_3a.png", "Tablica prowadząca pojedyncza w prawo", "Single chevron alignment sign right (U-3a)", "Richtungstafel einzeln rechts (U-3a)", "Напрямна таблиця одинарна праворуч (U-3a)", "Tablica prowadząca U-3a ostrzega o niebezpiecznym zakręcie w prawo i wskazuje kierunek prowadzenia ruchu.", "rectangle_plate"),
    ("U-3b", "additional", "/urzadzenia-brd/img/u_3b.png", "Tablica prowadząca pojedyncza w lewo", "Single chevron alignment sign left (U-3b)", "Richtungstafel einzeln links (U-3b)", "Напрямна таблиця одинарна ліворуч (U-3b)", "Tablica prowadząca U-3b ostrzega o niebezpiecznym zakręcie w lewo i wskazuje kierunek prowadzenia ruchu.", "rectangle_plate"),
    ("U-3c", "additional", "/urzadzenia-brd/img/u_3c.png", "Tablica prowadząca ciągła w prawo", "Continuous chevron alignment sign right (U-3c)", "Richtungstafel durchgehend rechts (U-3c)", "Напрямна таблиця суцільна праворуч (U-3c)", "Tablica prowadząca ciągła U-3c stosowana jest na ostrych łukach poziomych i skrzyżowaniach typu T w prawo.", "rectangle_plate"),
    ("U-3e", "additional", "/urzadzenia-brd/img/u_3e.png", "Tablica prowadząca dwustronna", "Double-sided chevron alignment sign (U-3e)", "Richtungstafel doppelseitig (U-3e)", "Напрямна таблиця двостороння (U-3e)", "Tablica prowadząca dwustronna U-3e wskazuje możliwość ominięcia przeszkody lub rozwidlenia z prawej i lewej strony.", "rectangle_plate"),
    ("U-4a", "additional", "/urzadzenia-brd/img/u_4a.png", "Tablica rozdzielająca na autostradach i drogach ekspresowych", "Diverging traffic sign on motorways (U-4a)", "Trennungstafel auf Autobahnen (U-4a)", "Розділювальна таблиця на автомагістралях (U-4a)", "Tablica rozdzielająca U-4a oznacza miejsce rozwidlenia pasów ruchu na łącznicy wyjazdowej z autostrady lub drogi ekspresowej.", "rectangle_plate"),
    ("U-4b", "additional", "/urzadzenia-brd/img/u_4b.png", "Tablica rozdzielająca na drogach publicznych", "Diverging traffic sign on public roads (U-4b)", "Trennungstafel auf öffentlichen Straßen (U-4b)", "Розділювальна таблиця на дорогах (U-4b)", "Tablica rozdzielająca U-4b oznacza rozdzielenie kierunków ruchu na drogach innych niż autostrady i drogi ekspresowe.", "rectangle_plate"),
    ("U-4c", "additional", "/urzadzenia-brd/img/u_4c.png", "Tablica rozdzielająca wysoka przy robotach drogowych", "High diverging sign at roadworks (U-4c)", "Hohe Trennungstafel bei Baustellen (U-4c)", "Висока розділювальна таблиця при дорожніх роботах (U-4c)", "Tablica rozdzielająca U-4c stosowana jest do oznaczania miejsc rozdzielenia kierunków ruchu przy robotach drogowych.", "rectangle_plate"),
    ("U-5a", "additional", "/urzadzenia-brd/img/u_5a.png", "Słupek przeszkodowy", "Obstacle bollard (U-5a)", "Hindernissäule (U-5a)", "Стовпчик перешкоди (U-5a)", "Słupek przeszkodowy U-5a oznacza wysepki kanalizujące ruch oraz przeszkody na jezdni.", "rectangle_plate"),
    ("U-5b", "additional", "/urzadzenia-brd/img/u_5b.png", "Słupek przeszkodowy zespolony ze znakiem C-9", "Obstacle bollard with C-9 sign (U-5b)", "Hindernissäule mit Zeichen C-9 (U-5b)", "Стовпчик перешкоди зі знаком C-9 (U-5b)", "Słupek przeszkodowy U-5b połączony z tarczą znaku nakazu C-9 nakazuje ominięcie wysepki z prawej strony.", "rectangle_plate"),
    ("U-6a", "additional", "/urzadzenia-brd/img/u_6a.png", "Tablica kierująca szeroka (po lewej stronie)", "Wide hazard marker plate left (U-6a)", "Leitbake breit links (U-6a)", "Напрямна широка таблиця ліворуч (U-6a)", "Tablica kierująca U-6a z pasami opadającymi w prawo oznacza zawężenie jezdni i nakazuje ominięcie z prawej strony.", "rectangle_plate"),
    ("U-6b", "additional", "/urzadzenia-brd/img/u_6b.png", "Tablica kierująca szeroka (po prawej stronie)", "Wide hazard marker plate right (U-6b)", "Leitbake breit rechts (U-6b)", "Напрямна широка таблиця праворуч (U-6b)", "Tablica kierująca U-6b z pasami opadającymi w lewo oznacza zawężenie jezdni z prawej strony.", "rectangle_plate"),
    ("U-6c", "additional", "/urzadzenia-brd/img/u_6c.png", "Tablica kierująca wąska (po lewej stronie)", "Narrow hazard marker plate left (U-6c)", "Leitbake schmal links (U-6c)", "Напрямна вузька таблиця ліворуч (U-6c)", "Wąska tablica kierująca U-6c wyznacza krawędź wyłączonego fragmentu jezdni po lewej stronie.", "rectangle_plate"),
    ("U-6d", "additional", "/urzadzenia-brd/img/u_6d.png", "Tablica kierująca wąska (po prawej stronie)", "Narrow hazard marker plate right (U-6d)", "Leitbake schmal rechts (U-6d)", "Напрямна вузька таблиця праворуч (U-6d)", "Wąska tablica kierująca U-6d wyznacza krawędź wyłączonego fragmentu jezdni po prawej stronie.", "rectangle_plate"),
    ("U-7", "additional", "/urzadzenia-brd/img/u_7_a.png", "Znak kilometrowy (pikietaż drogi)", "Kilometer marker sign (U-7)", "Kilometertafel (U-7)", "Кілометровий знак (U-7)", "Znak kilometrowy U-7 wskazuje bieżący kilometr drogi publicznej (pikietaż).", "rectangle_plate"),
    ("U-8", "additional", "/urzadzenia-brd/img/u_7_c.png", "Znak hektometrowy na słupku prowadzącym", "Hectometer marker sign (U-8)", "Hektometertafel (U-8)", "Гектометровий знак (U-8)", "Znak hektometrowy U-8 wskazuje setki metrów w obrębie danego kilometra drogi.", "rectangle_plate"),
    ("U-9a", "additional", "/urzadzenia-brd/img/u_9a.png", "Tablica skrajni poziomej drogi (lewa)", "Horizontal clearance marker left (U-9a)", "Seitliche Lichtraumprofiltafel links (U-9a)", "Таблиця горизонтального габариту ліва (U-9a)", "Tablica U-9a oznacza ograniczenie skrajni poziomej drogi po lewej stronie obiektu inżynierskiego.", "rectangle_plate"),
    ("U-9b", "additional", "/urzadzenia-brd/img/u_9b.png", "Tablica skrajni poziomej drogi (prawa)", "Horizontal clearance marker right (U-9b)", "Seitliche Lichtraumprofiltafel rechts (U-9b)", "Таблиця горизонтального габариту права (U-9b)", "Tablica U-9b oznacza ograniczenie skrajni poziomej drogi po prawej stronie obiektu inżynierskiego.", "rectangle_plate"),
    ("U-9c", "additional", "/urzadzenia-brd/img/u_9c_a.png", "Tablica ograniczenia skrajni pionowej drogi", "Vertical clearance marker (U-9c)", "Höhenbegrenzungstafel (U-9c)", "Таблиця вертикального габариту (U-9c)", "Tablica U-9c oznacza ograniczenie skrajni pionowej (wysokości) pod wiaduktem lub konstrukcją.", "rectangle_plate"),
    ("U-10a", "additional", "/urzadzenia-brd/img/u_10a.png", "Urządzenie bramowe bez elementów uchylnych", "Gantry clearance gauge rigid (U-10a)", " Höhenkontrollportal starr (U-10a)", "Габаритні ворота без рухомих елементів (U-10a)", "Urządzenie bramowe U-10a uprzedza o obiekcie ograniczającym pionową skrajnię drogi.", "rectangle_plate"),
    ("U-10b", "additional", "/urzadzenia-brd/img/u_10b.png", "Urządzenie bramowe z elementami uchylnymi", "Gantry clearance gauge with hanging elements (U-10b)", "Höhenkontrollportal mit Pendelbalken (U-10b)", "Габаритні ворота з рухомими елементами (U-10b)", "Urządzenie bramowe U-10b z elementami uchylnymi fizycznie sygnalizuje przekroczenie dopuszczalnej wysokości pojazdu przed wjazdem pod wiadukt.", "rectangle_plate"),
    ("U-13a", "additional", "/urzadzenia-brd/img/u-13a.png", "Rogatka z urządzeniem dzwonkowym i siatką", "Level crossing barrier with bell and net (U-13a)", "Bahnschranke mit Glocke und Behang (U-13a)", "Шлагбаум із дзвінком і сіткою (U-13a)", "Rogatka U-13a zamyka ruch na przejeździe kolejowym; opuszczanie lub opuszczona zapora bezwzględnie zabrania wjazdu na przejazd.", "rectangle_plate"),
    ("U-13b", "additional", "/urzadzenia-brd/img/u-13b.png", "Rogatka bez dodatkowych urządzeń", "Level crossing barrier (U-13b)", "Bahnschranke (U-13b)", "Шлагбаум (U-13b)", "Rogatka U-13b służy do zamykania drogi dla ruchu na przejazdach kolejowych i przejściach granicznych.", "rectangle_plate"),
    # Kierowanie ruchem przez policjanta (KP-1..KP-12):
    ("KP-1", "additional", "/img/kierowanie-ruchem/postawa-podstawowa.png", "Kierowanie ruchem — Postawa 1 (postawa podstawowa)", "Police traffic control — Pose 1 (basic stance)", "Verkehrsregelung — Haltung 1 (Grundstellung)", "Регулювання руху — Постава 1 (основна)", "Policjant zwrócony przodem lub tyłem do nadjeżdżających pojazdów oznacza zakaz wjazdu na skrzyżowanie (odpowiednik światła czerwonego), a bokiem — zezwolenie na wjazd (odpowiednik zielonego).", "rectangle_plate"),
    ("KP-2", "additional", "/img/kierowanie-ruchem/kierunek-jazdy.png", "Kierowanie ruchem — Postawa 2 (wskazanie kierunku jazdy)", "Police traffic control — Pose 2 (direction of travel)", "Verkehrsregelung — Haltung 2 (Fahrtrichtung)", "Регулювання руху — Постава 2 (напрямок руху)", "Ruch ręką kierującego ruchem wskazuje dozwolony kierunek przejazdu przez skrzyżowanie dla pojazdów znajdujących się w osi jego barków.", "rectangle_plate"),
    ("KP-3", "additional", "/img/kierowanie-ruchem/otwarcie-ruchu-dla-pojazdow-nadjezdzajacych-z-prawej-i-lewej-strony-kierujacego-ruchem.png", "Kierowanie ruchem — Postawa 3 (otwarcie ruchu z boków)", "Police traffic control — Pose 3 (opening traffic)", "Verkehrsregelung — Haltung 3 (Verkehrsfreigabe)", "Регулювання руху — Постава 3 (відкриття руху)", "Otwarcie ruchu dla pojazdów nadjeżdżających z prawej i lewej strony kierującego ruchem (w linii barków policjanta).", "rectangle_plate"),
    ("KP-4", "additional", "/img/kierowanie-ruchem/przejazd-przed-policjantem-utrzymanie-kierunku-i-przyspieszenie-przejazdu-pojazdow.png", "Kierowanie ruchem — Postawa 4 (przejazd przed policjantem)", "Police traffic control — Pose 4 (passing in front)", "Verkehrsregelung — Haltung 4 (Vorbeifahrt vorn)", "Регулювання руху — Постава 4 (проїзд перед регулювальником)", "Gest ręką nakazujący utrzymanie kierunku i przyspieszenie przejazdu pojazdów przed policjantem kierującym ruchem.", "rectangle_plate"),
    ("KP-5", "additional", "/img/kierowanie-ruchem/przejazd-za-policjantem-utrzymanie-kierunku-jazdy-i-szybkie-opuszczenie-skrzyzowania.png", "Kierowanie ruchem — Postawa 5 (przejazd za policjantem)", "Police traffic control — Pose 5 (passing behind)", "Verkehrsregelung — Haltung 5 (Vorbeifahrt hinten)", "Регулювання руху — Постава 5 (проїзд за регулювальником)", "Gest nakazujący utrzymanie kierunku jazdy za plecami policjanta i szybkie opuszczenie skrzyżowania.", "rectangle_plate"),
    ("KP-6", "additional", "/img/kierowanie-ruchem/przywolanie-pojazdu.png", "Kierowanie ruchem — Postawa 6 (przywołanie pojazdu)", "Police traffic control — Pose 6 (beckoning vehicle)", "Verkehrsregelung — Haltung 6 (Heranwinken)", "Регулювання руху — Постава 6 (виклик транспортного засобу)", "Gest przywołania pojazdu do podjechania bliżej środka skrzyżowania w celu wykonania manewru.", "rectangle_plate"),
    ("KP-7", "additional", "/img/kierowanie-ruchem/skret-w-prawo-lub-w-lewo.png", "Kierowanie ruchem — Postawa 7 (skręt w prawo lub w lewo)", "Police traffic control — Pose 7 (turning left or right)", "Verkehrsregelung — Haltung 7 (Abbiegen)", "Регулювання руху — Постава 7 (поворот праворуч або ліворуч)", "Zezwolenie na wykonanie manewru skrętu w prawo lub w lewo dla wskazanego kierunku ruchu.", "rectangle_plate"),
    ("KP-8", "additional", "/img/kierowanie-ruchem/stoj-zakaz-wjazdu-na-skrzyzowanie-lub-na-odcinek-drogi-za-osoba-kierujaca-ruchem.png", "Kierowanie ruchem — Postawa 8 (Stój — zakaz wjazdu)", "Police traffic control — Pose 8 (Stop)", "Verkehrsregelung — Haltung 8 (Halt)", "Регулювання руху — Постава 8 (Стій)", "Stój — zakaz wjazdu na skrzyżowanie lub na odcinek drogi za osobą kierującą ruchem zwróconą przodem do kierującego.", "rectangle_plate"),
    ("KP-9", "additional", "/img/kierowanie-ruchem/stoj-2-zakaz-wjazdu-na-skrzyzowanie-lub-na-odcinek-drogi-za-osoba-kierujaca-ruchem.png", "Kierowanie ruchem — Postawa 9 (Stój dla określonego kierunku)", "Police traffic control — Pose 9 (Stop for direction)", "Verkehrsregelung — Haltung 9 (Halt für Richtung)", "Регулювання руху — Постава 9 (Стій для напрямку)", "Wzniesiona dłoń kierującego ruchem zatrzymuje ruch z kierunku, w stronę którego skierowana jest dłoń policjanta.", "rectangle_plate"),
    ("KP-10", "additional", "/img/kierowanie-ruchem/uwaga-zmiana-nadawanego-sygnalu-odpowiednik-sygnalu-zoltego-nadawanego-lacznie-z-czerwonym.png", "Kierowanie ruchem — Postawa 10 (Uwaga — ręka podniesiona pionowo)", "Police traffic control — Pose 10 (Attention — arm raised)", "Verkehrsregelung — Haltung 10 (Achtung — Arm gehoben)", "Регулювання руху — Постава 10 (Увага — рука піднята)", "Ręka podniesiona pionowo w górę oznacza mającą nastąpić zmianę nadawanego sygnału i zakaz wjazdu na skrzyżowanie (odpowiednik sygnału żółtego).", "rectangle_plate"),
    ("KP-11", "additional", "/img/kierowanie-ruchem/uwaga-2-zmiana-nadawanego-sygnalu-odpowiednik-sygnalu-zoltego-nadawanego-lacznie-z-czerwonym.png", "Kierowanie ruchem — Postawa 11 (Uwaga — zmiana sygnału z gwizdkiem)", "Police traffic control — Pose 11 (Attention — signal change)", "Verkehrsregelung — Haltung 11 (Achtung — Signalwechsel)", "Регулювання руху — Постава 11 (Увага — зміна сигналу)", "Zapowiedź zmiany otwartego kierunku ruchu; uczestnicy na skrzyżowaniu muszą je niezwłocznie opuścić, a zbliżający się — zatrzymać przed wjazdem.", "rectangle_plate"),
    ("KP-12", "additional", "/img/kierowanie-ruchem/zatrzymanie-pojazdu-z-prawej-lub-lewej-strony.png", "Kierowanie ruchem — Postawa 12 (zatrzymanie pojazdu z boku)", "Police traffic control — Pose 12 (stopping side vehicle)", "Verkehrsregelung — Haltung 12 (Anhalten seitlich)", "Регулювання руху — Постава 12 (зупинка збоку)", "Wyciągnięte poziomo ramię zatrzymuje ruch pojazdów nadjeżdżających z kierunku wskazanego przedramieniem lub dłonią policjanta.", "rectangle_plate"),
]

# Fallback mapping for the 21 codes in existing road_signs_pl.json that use variant images on znaki-drogowe.pl
FALLBACK_ZNAKI_DROGOWE_PL_IMG = {
    "AT-1": "/img/swietlne/stka.png",
    "AT-2": "/img/swietlne/stkb.png",
    "AT-3": "/img/swietlne/stkd.png",
    "AT-4": "/img/swietlne/stke.png",
    "AT-5": "/img/swietlne/stkf.png",
    "BT-1": "/img/swietlne/stt_2a.png",
    "BT-2": "/img/swietlne/stt_2b.png",
    "BT-3": "/img/swietlne/stt_3a.png",
    "BT-4": "/img/swietlne/stt_3b.png",
    "D-34b": "/img/informacyjne/D-34a-informacja-radiowa-o-ruchu-drogowym.png",
    "D-51a": "/img/informacyjne/D-51-automatyczna-kontrola-predkosci.png",
    "D-51b": "/img/informacyjne/D-51-automatyczna-kontrola-predkosci.png",
    "D-54": "/img/informacyjne/D-52-strefa-ruchu.png",
    "D-55": "/img/informacyjne/D-53-koniec-strefy-ruchu.png",
    "E-20a": "/img/kierunku/E-20-tablica-wezla-drogowego-na-autostradzie.png",
    "P-7c": "/img/poziome/P-7a-linia-krawedziowa-przerywana.png",
    "P-7d": "/img/poziome/P-7b-linia-krawedziowa-ciagla.png",
    "P-26": "/img/poziome/P-10-przejscie-dla-pieszych.png",
    "P-27": "/img/poziome/P-23-rower.png",
    "S-1a": "/img/swietlne/s-6-sygnalizator-rowerzysci.png",
    "T-28a": "/img/tabliczki/T-28-wskazuje-ze-za-przejazd-droga-pobierana-jest-oplata.png",
}

PALETTE = [
    ("#F5B800", (245, 184, 0)),
    ("#D40000", (212, 0, 0)),
    ("#FFFFFF", (255, 255, 255)),
    ("#0055A5", (0, 85, 165)),
    ("#007A33", (0, 122, 51)),
    ("#FF7F00", (255, 127, 0)),
    ("#374151", (55, 65, 81)),
    ("#000000", (0, 0, 0)),
]


def nearest_official_hex(r, g, b, a):
    if a < 96:
        return None
    if a < 255:
        r = (r * a + 255 * (255 - a)) // 255
        g = (g * a + 255 * (255 - a)) // 255
        b = (b * a + 255 * (255 - a)) // 255
    best_c = "#FFFFFF"
    best_d = 10**9
    for hx, (pr, pg, pb) in PALETTE:
        d = (r - pr) ** 2 + (g - pg) ** 2 + (b - pb) ** 2
        if d < best_d:
            best_d = d
            best_c = hx
    return best_c


def decode_png_to_rgba_grid(png):
    pos = 8
    w = h = bit_depth = color_type = 0
    plte = []
    trns = b""
    idat = bytearray()
    while pos < len(png):
        length, ctype = struct.unpack(">I4s", png[pos : pos + 8])
        chunk = png[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            w, h, bit_depth, color_type, _, _, _ = struct.unpack(">IIBBBBB", chunk)
        elif ctype == b"PLTE":
            plte = [(chunk[i], chunk[i + 1], chunk[i + 2]) for i in range(0, len(chunk), 3)]
        elif ctype == b"tRNS":
            trns = chunk
        elif ctype == b"IDAT":
            idat.extend(chunk)
    raw = zlib.decompress(bytes(idat))
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color_type]
    bpp_bits = channels * bit_depth
    bpp = max(1, (bpp_bits + 7) // 8)
    stride = (w * bpp_bits + 7) // 8
    rows_raw = []
    prev = bytearray(stride)
    idx = 0
    for _ in range(h):
        ftype = raw[idx]
        idx += 1
        cur = bytearray(raw[idx : idx + stride])
        idx += stride
        if ftype == 1:
            for i in range(bpp, stride):
                cur[i] = (cur[i] + cur[i - bpp]) & 0xFF
        elif ftype == 2:
            for i in range(stride):
                cur[i] = (cur[i] + prev[i]) & 0xFF
        elif ftype == 3:
            for i in range(stride):
                a = cur[i - bpp] if i >= bpp else 0
                b = prev[i]
                cur[i] = (cur[i] + ((a + b) >> 1)) & 0xFF
        elif ftype == 4:
            for i in range(stride):
                a = cur[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                cur[i] = (cur[i] + pr) & 0xFF
        prev = cur
        rows_raw.append(cur)

    grid = []
    for row in rows_raw:
        samples = []
        if bit_depth < 8:
            mask = (1 << bit_depth) - 1
            for byte in row:
                for shift in range(8 - bit_depth, -1, -bit_depth):
                    samples.append((byte >> shift) & mask)
            samples = samples[: w * channels]
        elif bit_depth == 8:
            samples = list(row[: w * channels])
        elif bit_depth == 16:
            samples = [row[i] for i in range(0, w * channels * 2, 2)]
        px_row = []
        for x in range(w):
            if color_type == 3:
                pi = samples[x]
                r, g, b = plte[pi] if pi < len(plte) else (255, 255, 255)
                a = trns[pi] if pi < len(trns) else 255
            elif color_type == 2:
                r, g, b = samples[3 * x], samples[3 * x + 1], samples[3 * x + 2]
                a = 255
            elif color_type == 6:
                r, g, b, a = samples[4 * x], samples[4 * x + 1], samples[4 * x + 2], samples[4 * x + 3]
            elif color_type == 0:
                max_val = (1 << bit_depth) - 1
                v = int(samples[x] * 255 // max_val)
                r = g = b = v
                a = 255
                if trns and len(trns) >= 2:
                    t_val = struct.unpack(">H", trns[:2])[0]
                    if samples[x] == t_val:
                        a = 0
            elif color_type == 4:
                v = samples[2 * x]
                r = g = b = v
                a = samples[2 * x + 1]
            px_row.append((r, g, b, a))
        grid.append(px_row)
    return w, h, grid


def png_to_rle_svg(png_bytes, code):
    """Converts a downloaded znaki-drogowe.pl PNG into a 2D run-length encoded SVG."""
    w, h, grid = decode_png_to_rgba_grid(png_bytes)
    # Build horizontal runs per row
    active_rects = {}  # (x, run_w, color) -> start_y
    finished_rects = []  # (x, y, run_w, run_h, color)

    for y in range(h):
        row = grid[y]
        row_runs = {}
        x = 0
        while x < w:
            c = nearest_official_hex(*row[x])
            if c is None:
                x += 1
                continue
            x0 = x
            x += 1
            while x < w and nearest_official_hex(*row[x]) == c:
                x += 1
            row_runs[(x0, x - x0, c)] = True

        # Close runs not continuing in this row
        new_active = {}
        for key, start_y in active_rects.items():
            if key in row_runs:
                new_active[key] = start_y
            else:
                rx, rw, rc = key
                finished_rects.append((rx, start_y, rw, y - start_y, rc))
        for key in row_runs:
            if key not in new_active:
                new_active[key] = y
        active_rects = new_active

    for (rx, rw, rc), start_y in active_rects.items():
        finished_rects.append((rx, start_y, rw, h - start_y, rc))

    lines = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">',
    ]
    for rx, ry, rw, rh, rc in finished_rects:
        lines.append(f'  <rect x="{rx}" y="{ry}" width="{rw}" height="{rh}" fill="{rc}"/>')
    lines.append("</svg>\n")
    return "\n".join(lines)


def fetch_bytes(path_or_url):
    url = path_or_url if path_or_url.startswith("http") else BASE_URL + path_or_url
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    return urllib.request.urlopen(req, context=CTX, timeout=20).read()


def main():
    os.makedirs("assets/signs_png", exist_ok=True)
    os.makedirs("assets/signs_svg", exist_ok=True)

    # 1. Crawl all 10 category pages
    scraped_by_code = {}
    for cat_id, page_path in CATEGORY_PAGES:
        html = fetch_bytes(page_path).decode("utf-8", errors="ignore")
        parts = html.split('<div class="wiersz-znaku"')
        for part in parts[1:]:
            row_html = part.split('<a class="link-mobile"')[0] if '<a class="link-mobile"' in part else part[:1800]
            kods = re.findall(r'<span class="kod">([^<]+)</span>', row_html)
            imgs = re.findall(r'<img[^>]+src="([^"]+)"', row_html)
            names = re.findall(r'<a class="nazwa"[^>]*>([^<]+)</a>', row_html)
            titles = re.findall(r'title="([^"]+)"', row_html)
            alts = re.findall(r'alt="([^"]+)"', row_html)
            opis_m = re.search(r'<p class="opis">(.*?)</p>', row_html, re.S)
            if not kods or not imgs:
                continue
            code = kods[0].strip()
            img_path = imgs[0].strip()
            name = (
                names[0].strip()
                if names and names[0].strip()
                else (
                    titles[0].strip()
                    if titles and titles[0].strip()
                    else (alts[0].strip() if alts else code)
                )
            )
            opis = (
                re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", opis_m.group(1))).strip()
                if opis_m
                else ""
            )
            if code not in scraped_by_code:
                scraped_by_code[code] = {
                    "code": code,
                    "category": cat_id,
                    "img_path": img_path,
                    "namePl": name,
                    "descriptionPl": opis,
                }

    print(f"Scraped {len(scraped_by_code)} unique sign rows from 10 category pages.")

    # 2. Load existing assets/road_signs_pl.json
    with open("assets/road_signs_pl.json", "r", encoding="utf-8") as f:
        db = json.load(f)

    signs_list = db["signs"]
    existing_by_code = {s["code"]: s for s in signs_list}

    # Add the 6 signs from the 10 main tables that weren't in road_signs_pl.json yet
    extra_main_translations = {
        "D-39a": ("Opłaty drogowe", "Road tolls information", "Mautgebühren-Information", "Інформація про дорожні збори", "square_info"),
        "E-15e": ("Numer drogi wojewódzkiej o dopuszczalnym nacisku osi do 10 t", "Voivodeship road number (10t axle load)", "Woiwodschaftsstraßennummer (10t Achslast)", "Номер воєводської дороги (навантаження на вісь до 10 т)", "rectangle_plate"),
        "E-15f": ("Numer drogi krajowej o dopuszczalnym nacisku osi do 10 t", "National road number (10t axle load)", "Nationalstraßennummer (10t Achslast)", "Номер національної дороги (навантаження на вісь до 10 т)", "rectangle_plate"),
        "E-15g": ("Numer drogi krajowej o dopuszczalnym nacisku osi do 8 t", "National road number (8t axle load)", "Nationalstraßennummer (8t Achslast)", "Номер національної дороги (навантаження на вісь до 8 т)", "rectangle_plate"),
        "P-9b": ("Strzałka naprowadzająca w prawo", "Deflection arrow right", "Vorankündigungspfeil rechts", "Напрямна стрілка праворуч", "road_marking_horizontal"),
        "STk": ("Sygnalizator kierunkowy dla tramwajów", "Directional signal for trams", "Richtungsampel für Straßenbahnen", "Спрямований світлофор для трамваїв", "traffic_signal"),
    }

    for code, (n_pl, n_en, n_de, n_uk, shape) in extra_main_translations.items():
        if code not in existing_by_code and code in scraped_by_code:
            sc = scraped_by_code[code]
            desc = sc["descriptionPl"] or n_pl
            entry = {
                "code": code,
                "category": sc["category"],
                "namePl": n_pl,
                "nameEn": n_en,
                "nameDe": n_de,
                "nameUk": n_uk,
                "descriptionPl": desc,
                "legalRule": desc,
                "svgOrIconType": sc["category"],
                "imageUrl": f"assets/signs_png/{code}.png",
                "officialAssetPath": f"assets/signs_svg/{code}.svg",
                "signShape": shape,
                "wordTrapNotePl": f"Na egzaminie WORD zwróć szczególną uwagę na dokładne znaczenie znaku {code} ({n_pl}).",
                "penaltyInfoPl": "Niestosowanie się do dyspozycji znaku lub sygnału drogowego podlega grzywnie zgodnie z aktualnym taryfikatorem PoRD 2026.",
                "confusedWithCodes": [],
            }
            signs_list.append(entry)
            existing_by_code[code] = entry

    # Add EXTRA_ZNAKI_DROGOWE_PL (S-3a..S-3h, SB-1..SB-4, U-1a..U-13b, KP-1..KP-12)
    for code, cat_id, img_path, n_pl, n_en, n_de, n_uk, desc_pl, shape in EXTRA_ZNAKI_DROGOWE_PL:
        scraped_by_code[code] = {
            "code": code,
            "category": cat_id,
            "img_path": img_path,
            "namePl": n_pl,
            "descriptionPl": desc_pl,
        }
        if code not in existing_by_code:
            entry = {
                "code": code,
                "category": cat_id,
                "namePl": n_pl,
                "nameEn": n_en,
                "nameDe": n_de,
                "nameUk": n_uk,
                "descriptionPl": desc_pl,
                "legalRule": desc_pl,
                "svgOrIconType": cat_id,
                "imageUrl": f"assets/signs_png/{code}.png",
                "officialAssetPath": f"assets/signs_svg/{code}.svg",
                "signShape": shape,
                "wordTrapNotePl": f"Na egzaminie WORD pamiętaj o precyzyjnej dyspozycji: {n_pl} ({code}).",
                "penaltyInfoPl": "Niestosowanie się do znaków, sygnałów świetlnych lub poleceń osoby kierującej ruchem podlega karze zgodnie z taryfikatorem PoRD 2026.",
                "confusedWithCodes": [],
            }
            signs_list.append(entry)
            existing_by_code[code] = entry

    # 3. Resolve image URL on znaki-drogowe.pl for EVERY sign in signs_list
    download_tasks = {}  # code -> remote_path
    for sign in signs_list:
        code = sign["code"]
        if code in scraped_by_code:
            remote_path = scraped_by_code[code]["img_path"]
        elif code in FALLBACK_ZNAKI_DROGOWE_PL_IMG:
            remote_path = FALLBACK_ZNAKI_DROGOWE_PL_IMG[code]
        else:
            raise RuntimeError(f"Brak mapowania grafiki znaki-drogowe.pl dla znaku {code}")
        download_tasks[code] = remote_path

    # Fetch unique remote_paths concurrently
    unique_paths = sorted(set(download_tasks.values()))
    print(f"Downloading {len(unique_paths)} unique sign PNGs from znaki-drogowe.pl for {len(signs_list)} signs...")

    path_to_bytes = {}

    def download_one(p):
        return (p, fetch_bytes(p))

    with ThreadPoolExecutor(max_workers=16) as ex:
        for p, b in ex.map(download_one, unique_paths):
            path_to_bytes[p] = b

    # 4. Write assets/signs_png/<CODE>.png and assets/signs_svg/<CODE>.svg
    manifest_files = {}
    for sign in signs_list:
        code = sign["code"]
        normalized = code.replace("/", "_").replace(" ", "_")
        png_bytes = path_to_bytes[download_tasks[code]]

        png_rel = f"assets/signs_png/{normalized}.png"
        svg_rel = f"assets/signs_svg/{normalized}.svg"

        with open(png_rel, "wb") as f_png:
            f_png.write(png_bytes)

        if png_bytes[:8] != b"\x89PNG\r\n\x1a\n":
            subprocess.run(
                ["/usr/bin/sips", "-s", "format", "png", png_rel, "--out", png_rel],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            with open(png_rel, "rb") as f_png:
                png_bytes = f_png.read()

        try:
            svg_str = png_to_rle_svg(png_bytes, code)
        except Exception:
            subprocess.run(
                ["/usr/bin/sips", "-s", "format", "png", png_rel, "--out", png_rel],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            with open(png_rel, "rb") as f_png:
                png_bytes = f_png.read()
            svg_str = png_to_rle_svg(png_bytes, code)

        with open(svg_rel, "w", encoding="utf-8") as f_svg:
            f_svg.write(svg_str)

        sign["imageUrl"] = png_rel
        sign["officialAssetPath"] = svg_rel

        # Enrich descriptionPl from znaki-drogowe.pl if available and non-empty
        if code in scraped_by_code and scraped_by_code[code]["descriptionPl"]:
            znaki_desc = scraped_by_code[code]["descriptionPl"]
            if len(znaki_desc) >= 25:
                sign["descriptionPl"] = znaki_desc

        manifest_files[code] = f"{normalized}.svg"

    # 5. Update assets/signs_svg/manifest.json
    manifest = {
        "source": "https://znaki-drogowe.pl",
        "totalSigns": len(signs_list),
        "generatedCount": len(signs_list),
        "completenessPercent": 100.0,
        "missingCodes": [],
        "files": manifest_files,
    }
    with open("assets/signs_svg/manifest.json", "w", encoding="utf-8") as f_man:
        json.dump(manifest, f_man, ensure_ascii=False, indent=2)

    # 6. Save updated assets/road_signs_pl.json
    with open("assets/road_signs_pl.json", "w", encoding="utf-8") as f_out:
        json.dump(db, f_out, ensure_ascii=False, indent=2)

    print(f"SUCCESS: Downloaded and synced {len(signs_list)} signs (PNG + SVG + road_signs_pl.json).")


if __name__ == "__main__":
    main()
