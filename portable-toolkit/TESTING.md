# Validation multi-postes — kit portable

## Statut au 10 décembre 2026

- Audit Windows V1 et Defender V0.2.0 : testés sur un seul poste Windows 11 Pro.
- BitLocker Audit 1.0.0, Backup 1.1.0, menu : prototypes, aucun test réel à ce jour.
- Comparateur Defender : à tester.

## Matrice

| Cas | Attendu |
|---|---|
| Windows 11 Pro / Windows 10 Pro maintenu | HTML et JSON lisibles, état des protections conforme aux cmdlets natives |
| VM sans TPM / BitLocker absent | Erreur explicite ou information indisponible, aucune modification |
| Volume chiffré sans protecteur | Inventaire 0 ; export sans fichier |
| Support USB non protégé / même disque | Refus export |
| Support USB chiffré distinct, clés de VM de test | Export local après confirmation ; aucun secret dans le rapport |
| Annulation de l'export | Aucun fichier de récupération |
| Dossier avec espaces, lancement -File | Menu et sorties accessibles |
| GPO bloquant scripts | Respect de la politique ; ne pas contourner |
| Comparaison avant/après | Vérifier les valeurs communes et ignorer indices non stables |

## Critères de passage

Vérifier syntaxe PowerShell 5.1, absence de changement de configuration, exactitude des valeurs, confidentialité, gestion des erreurs et chemins. Tester en VM avec données synthétiques avant export réel. Documenter version, scénario, résultat et limites. Ne publier aucun rapport réel ni mot de passe.
