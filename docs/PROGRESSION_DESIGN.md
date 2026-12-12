# Progressions-Design

## Zielkurve

| Spielzeit | Erlebnis | Sichtbare Welt |
|---|---|---|
| 0–5 min | Bäume fällen, erste Upgrades, Eisen- und Stahlaxt | Hütte, kleiner Holzstapel |
| 5–15 min | Goldene Prunkaxt, alle fünf Upgrades im Einsatz, Level 7 | Holzstapel wächst, Wald wächst schneller nach |
| 15–30 min | Doppelaxt; danach erste Arbeiter (Phase 4) | Arbeiter laufen |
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
3. Offline-Ertrag später mit Faktor < 1 gegenüber aktivem Spiel (Startwert 50 %), gekappt auf 8 h,
   durch Upgrades erweiterbar.
4. Kein System darf eine andere Spielweise vollständig entwerten (aktives Klicken bleibt bis Phase 6 relevant
   durch Werkzeug-Synergien).

## Prestige (Konzept)

Ressource **„Goldene Eicheln“** = `floor((lifetime_coins / 1e6)^0.5)`. Bonus: +2 % globaler Ertrag je Eichel,
plus freischaltbare permanente Perks. Der Ledger führt bereits Lifetime-Werte, sodass die Formel ohne
Migration umsetzbar ist.

## Offene Balancing-Fragen

* Holzpreis konstant oder marktabhängig (Nachfrage sinkt bei Massenverkauf)? → Entscheidung in Phase 5.
* Seltene Baumarten (z. B. „Goldbirke“): Spawn-Gewicht vs. Sonderertrag – mit `BalanceSimulator` prüfbar.
* Ab ca. 20 min werden Fortschrittslücken länger (bis ~8 min vor der Titanaxt) → Arbeiter in Phase 4.
