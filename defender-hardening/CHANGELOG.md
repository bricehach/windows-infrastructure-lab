# Historique

## 0.2.0 — 2026-12-10

- Audit enrichi : protections noyau/identités, BitLocker, ASR nommées, menaces, performances, tâches, corrélation des scans, dates ISO 8601.
- Premier essai Windows 11 Pro : 185 résultats, HTML/JSON produits sans erreur de collecte signalée. Pas de rapport personnel publié.
- Limites : SmartScreen déclaré seulement, identifiants de scans non stables, compatibilité multi-postes et comparateur non validés. Les compteurs ne sont pas un score de conformité.


## 0.1.1 — Correctif PowerShell 5.1

- Initialisation du dossier `reports` après la liaison des paramètres, pour éviter un `$PSScriptRoot` vide lors de l'appel `powershell.exe -File`.
- Le paramètre `-OutputDirectory` reste disponible. Aucun changement de collecte ou de sécurité.
- Correctif publié, validation sur Windows à effectuer.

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
