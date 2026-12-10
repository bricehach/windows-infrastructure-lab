# Microsoft Defender & hardening Windows

Cette section regroupera les mesures de durcissement Windows et la configuration de Microsoft Defender dans une logique contrôlée et documentée.

## Kit portable — v0.2.0

- [Guide d'utilisation et confidentialité](PORTABLE-AUDIT.md)
- [Audit-Defender.ps1](scripts/Audit-Defender.ps1) : collecte locale HTML/JSON sans modification de configuration.
- [Run-Audit-Defender.cmd](scripts/Run-Audit-Defender.cmd) : lanceur Windows.
- [Compare-DefenderConfig.ps1](scripts/Compare-DefenderConfig.ps1) : comparaison avant/après, export CSV facultatif.
- [Plan de validation](TESTING.md) et [historique / feuille de route](CHANGELOG.md).
- [Audit Windows général](../audit-powershell/) : collecte système et matériel complémentaire.

## Sujets prévus

- Microsoft Defender Antivirus
- Microsoft Defender Firewall
- Protection cloud et réputation
- Attack Surface Reduction
- Controlled Folder Access
- Paramètres PowerShell utiles
- GPO de sécurité
- Réduction de la surface d'attaque
- Services et fonctions optionnelles
- Vérification après durcissement
- Compatibilité et effets secondaires
- Procédures de retour arrière

## Principe

Le hardening doit réduire le risque sans casser inutilement l'usage légitime du poste. Chaque modification doit être contextualisée, testée et réversible lorsque possible.

## Statut

V0.2.0 publiée et testée sur un poste Windows 11 Pro le 10 décembre 2026 ; 185 résultats, HTML et JSON produits. Validation multi-postes et comparateur à tester. Les profils et scripts de correction restent à développer. Le guide de hardening complet reste à consolider.

## Référence externe — winPEAS PowerShell

- [Consulter winPEAS.ps1 dans le dépôt PEASS-ng](https://github.com/peass-ng/PEASS-ng/blob/master/winPEAS/winPEASps1/winPEAS.ps1)
- [Accéder au fichier source brut](https://raw.githubusercontent.com/peass-ng/PEASS-ng/master/winPEAS/winPEASps1/winPEAS.ps1)
- [Projet amont PEASS-ng](https://github.com/peass-ng/PEASS-ng)

Cette variante PowerShell aide à inventorier un environnement Windows et à repérer des configurations susceptibles de permettre une élévation de privilèges. Le script comprend notamment des contrôles de permissions et de chemins de services non entourés de guillemets. Un signalement reste une piste à vérifier dans son contexte.

### Utilité dans ce laboratoire

Relier les constats d'énumération à des vérifications manuelles, puis documenter les corrections et leur effet. Cette référence complète les travaux de durcissement ; aucun rapport de test de ce script n'est publié ici.

### Utilisation et traçabilité

Utiliser sur ses machines ou dans un périmètre explicitement autorisé. Lire le code avant exécution et consigner le commit utilisé : le lien sur `master` évolue. Les sorties peuvent contenir des informations sensibles ; les anonymiser avant publication.

**Attribution :** projet PEASS-ng et contributeurs ; l'en-tête du script attribue cette adaptation à **@RandolphConley**. Merci pour ce travail partagé.

Référence consultée le **2 novembre 2026**. Le script n'a pas été exécuté pour cet ajout documentaire.
