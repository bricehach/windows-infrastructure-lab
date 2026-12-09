# Audit Windows 11 avec PowerShell

## Objectif

Collecter, dans un rapport HTML local et imprimable en PDF, les informations utiles au diagnostic d'un poste Windows 11 Pro. Cette démarche complète l'audit CMD du dépôt et privilégie l'observation avant toute correction.

## Version et validation

- V1.0 : première exécution réelle réussie le 9 décembre 2026 sur un Lenovo sous Windows 11 Pro, avec le paramètre `-Deep`.
- 27 sections en mode approfondi ; validation fonctionnelle sur un seul poste, pas une certification de compatibilité universelle.
- Compatible en conception avec Windows PowerShell 5.1 ; Windows 10 et PowerShell 7 non validés.

## Prérequis et exécution

Télécharger et relire le script. Ouvrir Windows PowerShell 5.1 en administrateur, puis se placer dans le dossier contenant le fichier.

```powershell
.\Audit-Windows11.ps1
.\Audit-Windows11.ps1 -Deep
```

Si le fichier téléchargé est bloqué et après vérification de sa provenance et de son contenu :

```powershell
Unblock-File .\Audit-Windows11.ps1
```

Respecter les politiques de sécurité de l'organisation. Ne pas modifier la stratégie d'exécution globale. Le rapport est enregistré sur le Bureau et ouvert dans le navigateur par défaut. Pour produire un PDF : Ctrl+P, puis Enregistrer au format PDF.

## Périmètre

| Domaine | Collecte |
|---|---|
| Système et matériel | Windows, build, CPU, mémoire, BIOS |
| Stockage | PnP, pilotes RST/VMD, disques, volumes, compteurs SMART, TRIM, événements |
| Services et journaux | Services arrêtés anormalement, SCM, sessions ETW, journaux |
| Performances et réseau | Processus, mémoire, interfaces, compteurs IP, connexions TCP agrégées |
| Sécurité | Defender, pare-feu, Secure Boot, TPM, état BitLocker, VBS/HVCI |
| Maintenance | Démarrage, WinGet, fiabilité, capteurs ACPI |
| Intégrité (option -Deep) | DISM ScanHealth et SFC VerifyOnly |

## Interprétation et retour arrière

Le script ne lance pas de réparation, ne modifie pas les pilotes, ne change pas les paramètres de sécurité. Il crée un rapport local et les utilitaires Windows peuvent générer leurs propres journaux. Aucun retour arrière de configuration n'est attendu ; supprimer le rapport local si nécessaire. Une absence de données ou un état WMI `Unknown` ne suffit pas à démontrer une panne. `FullyEncrypted` ne signifie pas que `ProtectionStatus` est actif. Les compteurs réseau et CPU cumulés ne constituent pas une mesure instantanée. Vérifier les fournisseurs des événements avant d'interpréter leurs identifiants.

## Confidentialité

Ne pas publier les rapports réels : identifiants matériels, SID, messages de journaux et noms d'applications peuvent être sensibles. Le script ne demande pas les clés de récupération BitLocker ni les adresses distantes des connexions TCP. Il ne garantit pas l'anonymisation des journaux. Contrôler et expurger les données avant toute transmission. Le `.gitignore` local exclut les rapports portant le nom généré par le script ; il ne remplace pas une revue avant commit.

## Limites de la V1 et suite

Voir [CHANGELOG.md](CHANGELOG.md) pour les limites observées et la feuille de route. Ne pas désinstaller un contrôleur de stockage ni modifier le mode VMD/AHCI sur la seule base du rapport. Sauvegarder les données et vérifier les clés de récupération avant intervention sensible.

## Références techniques

- [Documentation PowerShell](https://learn.microsoft.com/powershell/)
- [Documentation Windows](https://learn.microsoft.com/windows/)

[Retour au dépôt](../README.md)
