# Historique et feuille de route

## 1.0 — 2026-12-09

- Collecte Windows et sécurité en HTML local, jusqu'à 27 sections.
- Mode `-Deep` : vérification non réparatrice DISM et SFC.
- Exécution réelle réussie sur un poste Windows 11 Pro.
- Le cas pratique a permis de distinguer des états WMI indéterminés de véritables erreurs PnP, de repérer des événements disque et de distinguer chiffrement BitLocker et protection active. Aucun rapport individuel n'est publié.

### Limites observées

- Filtrage stockage par ID uniquement : des fournisseurs non liés au stockage sont inclus et peuvent consommer la limite de 100 événements.
- Sorties natives : encodage de PnP et SFC imparfait ; caractères NUL possibles.
- Identification insuffisante des disques externes et correspondance historique des numéros de disque non établie.
- SMART et capteurs ACPI parfois incomplets.
- Compteurs réseau et CPU cumulatifs, non différentiels.
- Données sensibles possibles dans les rapports ; aucune anonymisation complète.

## 2.0 — Prévue, non implémentée ni testée

- Filtrer les événements par fournisseur, ID et niveau appropriés.
- Corriger l'encodage des sorties natives et supprimer les caractères de contrôle indésirables.
- Inventorier numéros de disques, bus et périphériques USB présents.
- Collecter les types de protecteurs BitLocker sans afficher les clés ni identifiants de récupération.
- Ajouter une mesure différentielle des compteurs réseau, l'analyse de l'alimentation et des échecs Windows Update.
- Distinguer erreurs, avertissements, informations indisponibles et contrôles réussis ; produire une synthèse priorisée.
- Comparer deux rapports et ajouter une option d'expurgation des identifiants personnels.
- Tester sur plusieurs configurations avant toute affirmation de compatibilité élargie.
