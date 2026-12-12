# Progressions-Design

## Zielkurve

| Spielzeit | Erlebnis | Sichtbare Welt |
|---|---|---|
| 0–5 min | Bäume fällen, erste Upgrades, Eisen- und Stahlaxt | Hütte, kleiner Holzstapel |
| 5–15 min | Erste Gehilfen (~7 min), Goldene Prunkaxt, Level 7 | Gehilfen spalten Holz, Träger laufen den Pfad |
| 15–60 min | Förster und Träger ausbauen, Betriebs-Upgrades, Doppelaxt, Level 14 | Wald voller Arbeiter, Holz fließt automatisch |
| 30 min–2 h | Sägewerk, Bretter, Produktionskette | Erste Maschinen, Rauch, Förderband |
| 2–10 h | Neue Regionen (Nadelwald, Bergwald), Forschung | Weitere Szenen, größere Gebäude |
| 10 h+ | Prestige-Zyklen, Spezialisierungen | Industrielles Sägewerk, Holzlager, Kran |

## Formeln (aktuell)

* **XP pro Level**: `xp(L) = round(20 · L^1.55)` → L1: 20, L2: 59, L5: 242, L10: 709.
* **Kostenkurven**: `cost(n) = round(base · growth^n)`; Bulk-Kauf als geschlossene geometrische Reihe
  (`EconomyMath.bulk_cost`), maximale Kaufmenge in O(1) (`max_affordable`).
* **Verkauf**: `floor(menge · preis · multiplikator)`; Restmengen < 1 bleiben im Lager.
  Der Multiplikator kommt aus dem Upgrade Holzhandel.
* **Upgrade-Kosten**: `cost(stufe) = round(grundkosten · wachstum^stufe)` (Wachstum 1,42–1,55).
* **Upgrade-Wirkung**: `mult(stufe) = 1 + effekt_pro_stufe · stufe` (linear je Upgrade); mehrere Upgrades mit
  gleichem Effekt werden multipliziert.
* **Level-Anforderung**: `level(stufe) = basis + floor(stufe · schrittweite)` – Käufe brauchen Fortschritt, nicht
  nur Münzen.
* **Abgeleitete Werte**: Schaden = Axtschaden × Schärfe; Schlagdauer = 0,6 s ÷ Fällgeschwindigkeit;
  Lauftempo = 360 px/s × Ausdauer; Nachwuchs = Zeit × 1/Aufforstung.
* **Level-Belohnung**: `5 · neues_level` Münzen pro Level-up.
* **Arbeiter-Kosten**: `cost(n) = round(basis · wachstum^n)` je Rolle; ×10 und Max über
  `EconomyMath.bulk_cost` / `max_affordable` (geschlossene Form).
* **Arbeiter-Produktion**: `holz/s = min(Σ Gehilfen · 0,4 · Schuppen, (1,5 + Σ Förster · 0,5) · Baumschule)`;
  Träger verkaufen `Σ Träger · 1,0 · Ochsenkarren` Holz/s aus dem Lager zum Holzpreis.
* **Offline-Faktor**: `0,5 · (1 + 0,2 · Nachtwache)`, höchstens 1,0; gilt nur für Arbeiter, das Nachwachsen der
  eigenen Bäume läuft offline vollständig.
* **Äxte**: Schaden 1 → 2 → 4 → 8 → 16 → 32 (jede Stufe ×2), Preis 0 / 25 / 150 / 450 / 2 500 / 12 000,
  Level 1 / 1 / 3 / 4 / 7 / 10.
* **Holzstapel-Visualisierung**: `logs = 1 + 5 · log10(holz + 1)` (max. 21) – wächst über viele
  Größenordnungen sichtbar.

## Balancing-Leitlinien

Messverfahren, Annahmen und Ergebnisse des Phase-3-Passes: [BALANCING.md](BALANCING.md).


1. Jede Kaufentscheidung soll in **30–90 s** aktiver Spielzeit erreichbar sein, Meilensteine (neue Mechanik)
   alle **5–15 min**.
2. Wachstum von Kosten (exponentiell) > Wachstum von Ertrag (polynomiell × Multiplikatoren) → Prestige wird
   gegen Stunde 8–12 attraktiv, nicht früher.
3. Offline-Ertrag mit Faktor < 1 gegenüber aktivem Spiel (Startwert 50 %, mit Nachtwache bis 100 %),
   gekappt auf 8 h.
4. Kein System darf eine andere Spielweise vollständig entwerten (aktives Klicken bleibt bis Phase 6 relevant
   durch Werkzeug-Synergien).

## Prestige (Konzept)

Ressource **„Goldene Eicheln“** = `floor((lifetime_coins / 1e6)^0.5)`. Bonus: +2 % globaler Ertrag je Eichel,
plus freischaltbare permanente Perks. Der Ledger führt bereits Lifetime-Werte, sodass die Formel ohne
Migration umsetzbar ist.

## Offene Balancing-Fragen

* Holzpreis konstant oder marktabhängig (Nachfrage sinkt bei Massenverkauf)? → Entscheidung in Phase 5.
* Seltene Baumarten (z. B. „Goldbirke“): Spawn-Gewicht vs. Sonderertrag – mit `BalanceSimulator` prüfbar.
* Nach 60 min liefern Arbeiter 83–88 % des Holzes. Ob Prestige (Phase 6) das aktive Spiel wieder stärker
  gewichten soll, wird dort entschieden.
* Offline-Kappung 8 h: per Upgrade verlängern (z. B. „Vorarbeiter“) oder fix lassen?
