# Progressions-Design

## Zielkurve

| Spielzeit | Erlebnis | Sichtbare Welt |
|---|---|---|
| 0–5 min | Bäume fällen, erste Axt kaufen | Hütte, kleiner Holzstapel |
| 5–30 min | Stahlaxt, erste Arbeiter | Holzstapel wächst, Arbeiter laufen |
| 30 min–2 h | Sägewerk, Bretter, Produktionskette | Erste Maschinen, Rauch, Förderband |
| 2–10 h | Neue Regionen (Nadelwald, Bergwald), Forschung | Weitere Szenen, größere Gebäude |
| 10 h+ | Prestige-Zyklen, Spezialisierungen | Industrielles Sägewerk, Holzlager, Kran |

## Formeln (aktuell)

* **XP pro Level**: `xp(L) = round(20 · L^1.55)` → L1: 20, L2: 59, L5: 242, L10: 709.
* **Kostenkurven**: `cost(n) = round(base · growth^n)`; Bulk-Kauf als geschlossene geometrische Reihe
  (`EconomyMath.bulk_cost`), maximale Kaufmenge in O(1) (`max_affordable`).
* **Verkauf**: `floor(menge · preis · multiplikator)`; Restmengen < 1 bleiben im Lager.
* **Holzstapel-Visualisierung**: `logs = 1 + 5 · log10(holz + 1)` (max. 21) – wächst über viele
  Größenordnungen sichtbar.

## Balancing-Leitlinien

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
* Seltene Baumarten (z. B. „Goldbirke“): Spawn-Gewicht vs. Sonderertrag – Tests mit Telemetrie-freiem
  Simulationsskript geplant.
