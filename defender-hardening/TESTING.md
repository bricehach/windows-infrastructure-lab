# Plan de validation — v0.2.0

Statut : premier essai Windows 11 Pro le 10 décembre 2026 réussi (185 résultats HTML/JSON). Les autres scénarios et le comparateur restent à tester. Ne pas confondre publication du code et validation fonctionnelle.

| Cas | Résultat attendu |
|---|---|
| Windows 11 Pro, Defender actif, administrateur | HTML + JSON lisibles, contrôles présents |
| Windows 10, Defender actif | Collecte disponible, écarts de propriétés signalés |
| Exécution non élevée | Limitation indiquée, pas de changement de sécurité |
| Defender passif ou antivirus tiers | Mode documenté, interprétation contextuelle |
| Poste GPO/MDM | Aucun changement de politique ; limites documentées |
| ASR vide ou incohérent | Aucun faux contrôle attribué à une règle non identifiée |
| Journal inaccessible ou vide | Limite signalée ou zéro événement selon le résultat réel |
| USB avec espace dans le chemin | Lanceur fonctionnel et sortie locale |
| Données sensibles | Minimisation par défaut, aucune clé de récupération ; option de détails locaux à contrôler séparément |
| Comparaison de deux JSON | Différences, ajouts et suppressions ; aucune modification Windows |
| Sortie non accessible en écriture | Erreur explicite, aucune modification de protection |

## Validation manuelle

1. Vérifier la syntaxe dans Windows PowerShell 5.1 (`[System.Management.Automation.Language.Parser]::ParseFile`).
2. Comparer les résultats à `Get-MpComputerStatus`, `Get-MpPreference` et aux profils de pare-feu effectifs.
3. Vérifier les états avant/après pour confirmer l'absence de changement de configuration.
4. Contrôler le contenu du HTML et du JSON, la gestion des données indisponibles et les permissions.
5. Documenter les anomalies avec des exemples synthétiques ; ne pas publier de rapports clients.
