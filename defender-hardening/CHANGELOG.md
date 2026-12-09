# Historique

## 0.1.0 — 2026-12-09 — prototype non testé sous Windows

- Audit local Defender HTML/JSON, contrôles de référence indicatifs, inventaire ASR, compteurs d'exclusions, profils firewall, événements agrégés.
- Lanceur CMD respectant la stratégie d'exécution.
- Comparateur JSON et export CSV facultatif.
- Documentation d'usage, confidentialité et plan de tests.

## Feuille de route

- Valider sous Windows 10/11, Defender actif/passif, poste administré et non administré.
- Enrichir le référentiel ASR (GUID, noms et prerequis) et les contrôles de politique effective, SmartScreen et mises à jour.
- Ajouter des profils versionnés Bureau, Professionnel, Lab Cyber et SOC/DFIR, avec sources et exceptions documentées.
- Préparer une sauvegarde locale protégée des paramètres modifiables ; scripts de correction avec simulation, confirmation, journal et restauration ciblée.
- Ajouter tests Pester et exemples synthétiques, puis release après validation.
