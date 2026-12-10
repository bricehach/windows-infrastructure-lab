# Module BitLocker — prototype

Audit 1.0.0 et sauvegarde 1.1.0 : Windows 10/11, PowerShell 5.1, administrateur, tests réels à effectuer.

- Audit-BitLocker.ps1 : découverte automatique, TPM, protection, conversion, types et nombres de protecteurs, HTML/JSON sans secrets.
- Backup-BitLockerRecovery.ps1 : inventaire automatique par défaut ; export explicite des mots de passe existants uniquement sur support USB distinct, chiffré BitLocker, protégé et déverrouillé. Confirmation interactive. Aucun protecteur créé, aucun changement de configuration.
- Export depuis une session PowerShell autorisée : `.\Backup-BitLockerRecovery.ps1 -MountPoint C:,D: -Export -Destination 'E:\Recovery'` (adapter lettres et dossier existant). Ne jamais envoyer les fichiers de récupération, même pour validation. Le support doit être conservé séparément, avec son propre moyen de récupération. Le bus USB est un indicateur, pas une preuve de contrôle physique.
- Un volume FullyEncrypted mais Protection Off n'est pas protégé contre l'accès physique. Zéro protecteur signifie aucun mot de passe à sauvegarder. Ne pas modifier automatiquement ; sauvegarder les données, puis suivre les procédures Microsoft si activation souhaitée.
- Tests : volumes sans protecteur, protection suspendue, USB non chiffré (refus), même disque (refus), USB chiffré distinct, annulation et contrôle des sorties. Ne tester l'export qu'avec des clés de VM de test.

Références : https://learn.microsoft.com/windows/security/operating-system-security/data-protection/bitlocker/operations-guide et https://learn.microsoft.com/powershell/module/bitlocker/get-bitlockervolume
