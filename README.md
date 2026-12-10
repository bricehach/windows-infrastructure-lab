# Windows Infrastructure Lab

## Administration • Sécurité • Dépannage • Documentation

Ce repository fait partie de **[Projet 00 — Portfolio professionnel LinkedIn + GitHub]**.

Il a pour objectif de transformer des travaux réels d'administration, de dépannage et de sécurisation Windows en une base de connaissances **pratique, vérifiable et réutilisable**.

> **Comprendre avant de modifier. Vérifier après chaque changement. Documenter le retour arrière.**

---

## Objectif

Ce dépôt ne cherche pas à constituer une simple collection de commandes ou de scripts. Chaque ressource doit permettre de comprendre :

- ce que fait Windows ;
- pourquoi une modification est envisagée ;
- quels sont les risques ou effets secondaires possibles ;
- comment vérifier le résultat ;
- comment revenir en arrière lorsque cela est possible.

Les sujets couverts concernent principalement **Windows 10 et Windows 11 Pro**, l'administration poste de travail, le hardening, la maintenance, le diagnostic et le troubleshooting.

---

## Méthode documentaire

~~~text
Contexte
   ↓
Objectif
   ↓
Prérequis
   ↓
Comprendre le mécanisme
   ↓
Procédure
   ↓
Vérification
   ↓
Risques / limites
   ↓
Retour arrière
   ↓
Troubleshooting
   ↓
Ce qu'il faut retenir
~~~

Les contenus seront classés selon quatre formats :

| Type | Utilité |
|---|---|
| **GUIDE** | Réaliser une tâche de manière reproductible |
| **REFERENCE** | Retrouver rapidement commandes, paramètres et informations |
| **LAB** | Reproduire un diagnostic ou une expérience |
| **EXPLAINED** | Comprendre un mécanisme, ses effets et ses limites |

---

## Structure du repository

| Domaine | Contenu |
|---|---|
| [installation/](installation/) | [Installation, mise à niveau et dépannage Windows 10/11](installation/guide-installation-mise-a-niveau-windows-10-11.md) |
| [privacy-telemetry/](privacy-telemetry/) | Confidentialité, télémétrie, collecte et transparence |
| [winget/](winget/) | Maintenance et mise à jour des applications |
| [drivers-bios/](drivers-bios/) | Pilotes, BIOS, compatibilité et diagnostic |
| [audit-cmd/](audit-cmd/) | Audit, diagnostic et réparations Windows avec l’invite de commandes |
| [audit-powershell/](audit-powershell/) | Audit automatisé Windows 11 avec PowerShell, rapport HTML et vérifications de sécurité |
| [boot-repair/](boot-repair/) | [Guide avancé de réparation du démarrage](boot-repair/guide-avance-demarrage-windows-10-11.md) |
| [bsod/](bsod/) | [Guide avancé d’analyse des BSOD](bsod/guide-analyse-bsod-windows-10-11.md) |
| [event-logs/](event-logs/) | Journaux Windows et Event ID utiles |
| [defender-hardening/](defender-hardening/) | Microsoft Defender, GPO, hardening et kit portable d'audit |
| [bitlocker/](bitlocker/) | Audit du chiffrement et sauvegarde locale de récupération — prototypes |
| [portable-toolkit/](portable-toolkit/) | Menu d'audit multi-module — prototype |
| [troubleshooting/](troubleshooting/) | Cas de dépannage documentés |

---

## Principes de sécurité et de fiabilité

Avant publication, chaque procédure doit être relue selon les critères suivants :

1. **Utilité** — apporte-t-elle une solution ou une compréhension concrète ?
2. **Exactitude** — commandes, paramètres et effets ont-ils été vérifiés ?
3. **Contexte** — versions Windows, éditions et prérequis sont-ils précisés ?
4. **Sécurité** — aucun secret, donnée privée ou information client n'est publié.
5. **Réversibilité** — le retour arrière est documenté lorsqu'il existe.
6. **Validation** — la procédure indique comment vérifier son résultat.
7. **Sources** — les éléments évolutifs sont reliés à des sources fiables lorsque nécessaire.

---

## Positionnement dans le portfolio

Ce repository complète les autres axes du portfolio :

- infrastructure et systèmes Windows ;
- cybersécurité / SOC ;
- DFIR et analyse de logs ;
- réseau et Linux ;
- automatisation ;
- IA appliquée à l'IT et à la cybersécurité.

L'objectif est de montrer non seulement **ce qui fonctionne**, mais aussi **comment diagnostiquer, sécuriser, vérifier et documenter un environnement Windows**.

---

## Statut

Repository actif et en construction progressive.

### Publié

- [Kit portable Microsoft Defender](defender-hardening/) — v0.2.0 testée sur un poste Windows 11 Pro, collecte HTML/JSON enrichie ; validation multi-postes à poursuivre.
- [Module BitLocker](bitlocker/) — audit 1.0.0 et sauvegarde 1.1.0, prototypes à tester.
- [Menu portable](portable-toolkit/) — lanceur et [guide de validation](portable-toolkit/TESTING.md).

- [Audit automatisé Windows 11 avec PowerShell](audit-powershell/) — script V1.0 testé sur un poste réel, documentation et feuille de route V2.

- [Audit et maintenance Windows 10/11 avec CMD](audit-cmd/) — cours pédagogique en Markdown et Word.
- [Installation, mise à niveau et dépannage Windows 10/11](installation/) — notes de cours en Markdown.
- [Réparation avancée du démarrage Windows 10/11](boot-repair/) — guide Markdown.
- [Analyse avancée des BSOD Windows 10/11](bsod/) — guide Markdown.

### Références externes

- [winPEAS PowerShell — source PEASS-ng et contexte d'utilisation](defender-hardening/README.md#référence-externe--winpeas-powershell) : énumération Windows, permissions et pistes de durcissement.

### À publier ou structurer

- Compte administrateur local et vérifications post-installation ;
- confidentialité et télémétrie ;
- Winget et maintenance applicative ;
- pilotes et BIOS ;
- journaux Windows et Event ID ;
- Microsoft Defender et hardening ;
- troubleshooting transversal.
