# Windows Defender Portable Audit Toolkit — v0.1.1

Prototype de collecte locale, sans installation ni changement de configuration. Cibles : Windows 10/11 et Windows PowerShell 5.1. La V0.1.0 a produit un rapport HTML lors d'un test réel sous Windows 11 Pro. Le correctif V0.1.1 reste à valider sur Windows.

## Utilisation portable

Copier `scripts/Audit-Defender.ps1` et `scripts/Run-Audit-Defender.cmd` dans un dossier accessible en écriture, par exemple sur une clé USB personnelle chiffrée. Relire le code et vérifier la provenance. Ouvrir Windows PowerShell en administrateur, se placer dans ce dossier, puis :

```powershell
.\Audit-Defender.ps1 -OpenReport
.\Audit-Defender.ps1 -Days 30 -OutputDirectory 'E:\Audits\PC01'
```

Si la stratégie locale bloque les scripts sur un poste personnel autorisé, après revue du code, on peut lancer un processus temporaire sans modifier la politique persistante :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Audit-Defender.ps1" -OutputDirectory ".\reports" -Days 30 -OpenReport
```

Ne pas utiliser cette option pour contourner une politique organisationnelle. Ou lancer le fichier CMD en administrateur. Le lanceur respecte la stratégie d'exécution en vigueur. Si un fichier téléchargé est bloqué, après vérification de sa provenance, `Unblock-File .\Audit-Defender.ps1` peut retirer le marquage de téléchargement ; respecter les GPO/MDM et ne pas contourner les règles de l'organisation.

Par défaut, deux fichiers HTML et JSON sont créés dans `reports` à côté du script, avec horodatage et suffixe aléatoire. Le HTML est imprimable en PDF avec Ctrl+P. Le JSON est destiné au comparateur. Aucun envoi automatique. Ne pas utiliser sur un ordinateur sans autorisation.

## Périmètre

- Antivirus et mode actif/passif, signatures, protection temps réel, comportementale, IOAV, NIS et Tamper Protection.
- MAPS, niveau cloud, soumission d'échantillons, blocage à première observation, PUA.
- Network Protection, Controlled Folder Access, inventaire GUID et modes ASR configurés.
- Nombre d'exclusions et exceptions, sans leurs chemins.
- Profils du pare-feu ActiveStore, inventaire et comptage d'événements Defender par ID, rétention disponible.

## Interprétation

P1 = investigation prioritaire ; P2 = amélioration à examiner ; REVIEW = décision selon le contexte ; UNKNOWN = donnée absente ou inaccessible ; OK = valeur attendue par le profil local indicatif ; INFO = inventaire. Ce profil n'est ni une baseline Microsoft officielle ni une preuve de conformité. Le seuil de deux jours pour l'âge des signatures est une convention de surveillance locale. Les règles ASR absentes du résultat ne sont pas automatiquement déclarées désactivées. Les modes passifs, antivirus tiers, GPO et MDM exigent une analyse contextuelle. L'état des exclusions peut être masqué par politique. Les événements sont limités à 5001 et leur rétention peut être insuffisante. Le script ne réalise aucun test de détection ni analyse antimalware active.

## Comparaison avant/après

```powershell
.\Compare-DefenderConfig.ps1 -Before '.\reports\avant.json' -After '.\reports\apres.json' -OutputPath '.\reports\comparaison.csv'
```

Utiliser deux rapports du même poste, même version de script et même fenêtre de collecte. Le comparateur affiche les différences de valeur et d'état, sans appliquer de réglage. Les horodatages et compteurs évoluent naturellement. Il ne vérifie pas l'identité de la machine, volontairement omise du rapport.

## Confidentialité

Le collecteur ne demande ni nom de machine ni nom de compte, ni chemin d'exclusion ni adresse IP, ni clé BitLocker. Les informations de version, horodatage et configuration restent sensibles. Contrôler les rapports avant partage, définir la rétention, protéger la clé USB et supprimer les rapports selon les règles de l'organisation. Ne jamais déposer de rapports réels dans le GitHub public. Le .gitignore réduit le risque de commit accidentel sans garantir la confidentialité.

## Validation et maintenance

Voir [plan de tests](TESTING.md) et [historique](CHANGELOG.md). Les futurs scripts de correction seront séparés, explicites, documentés et testés sur VM avant publication. Aucun profil de durcissement n'est encore appliqué automatiquement.

## Références Microsoft

- https://learn.microsoft.com/en-us/defender-endpoint/microsoft-defender-antivirus-using-powershell
- https://learn.microsoft.com/en-us/defender-endpoint/cloud-protection-configure
- https://learn.microsoft.com/defender-endpoint/attack-surface-reduction
- https://learn.microsoft.com/en-us/windows/security/threat-protection/microsoft-defender-atp/enable-attack-surface-reduction
- https://learn.microsoft.com/defender-endpoint/enable-controlled-folders
- https://learn.microsoft.com/defender-endpoint/detect-block-potentially-unwanted-apps-microsoft-defender-antivirus

Sources consultées le 9 décembre 2026.
