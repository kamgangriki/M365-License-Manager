# 💰 M365-License-Manager

Système d'analyse et d'optimisation des licences Microsoft 365 en PowerShell. Détecte les licences inutilisées, les comptes inactifs et les licences surdimensionnées — avec génération d'un rapport HTML professionnel incluant les économies potentielles.

> 💡 Projet développé dans le cadre de ma formation en Mastère 2 Architecte Système Réseau et Sécurité, simulant l'optimisation des coûts de licences M365 réalisée par les administrateurs systèmes en entreprise.

---

## 📋 Fonctionnalités

| Fonctionnalité | Description |
|----------------|-------------|
| 🔍 **Analyse des licences** | Analyse toutes les licences M365 attribuées |
| 💡 **Détection des gaspillages** | Identifie les licences inutilisées ou surdimensionnées |
| 💰 **Calcul des économies** | Calcule les économies mensuelles et annuelles possibles |
| 📊 **Rapport HTML** | Génère un rapport visuel avec recommandations priorisées |
| 📝 **Journalisation** | Log horodaté de chaque analyse |

---

## 📁 Structure du projet
M365-License-Manager/
│
├── scripts/
│   └── Invoke-LicenseOptimizer.ps1    # Script principal d'analyse
├── data/
│   └── licenses.csv                   # Fichier d'entrée des licences
├── reports/
│   └── license-report.html            # Rapport HTML généré automatiquement
└── logs/
└── license-optimizer.log          # Journal des analyses

---

## 📄 Format du fichier CSV

```csv
Utilisateur,Email,Departement,Licence,DerniereConnexion,StatutCompte,CoutMensuel
Riki Kamgang,riki.kamgang@entreprise.fr,IT,Microsoft365-E3,2026-05-10,Actif,22
David Petit,david.petit@entreprise.fr,Marketing,Microsoft365-E3,2025-10-01,Inactif,22
Grace Morel,grace.morel@entreprise.fr,IT,Microsoft365-E5,2026-05-11,Actif,35
```

### Licences supportées

| Licence | Coût mensuel | Usage recommandé |
|---------|-------------|-----------------|
| `Microsoft365-E1` | 8€ | Utilisateurs basiques |
| `Microsoft365-E3` | 22€ | Utilisateurs standard |
| `Microsoft365-E5` | 35€ | IT, Direction uniquement |

---

## ⚙️ Prérequis

- Windows 10 / 11
- PowerShell 5.1 ou PowerShell 7+
- Aucune dépendance externe — fonctionne nativement

---

## 🚀 Installation

```powershell
# Cloner le repo
git clone https://github.com/kamgangriki/M365-License-Manager.git
cd M365-License-Manager

# Autoriser l'exécution des scripts
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

---

## 📖 Utilisation

### Analyse basique

```powershell
cd scripts
.\Invoke-LicenseOptimizer.ps1
```

### Avec paramètres personnalisés

```powershell
# Changer le seuil d'inactivité
.\Invoke-LicenseOptimizer.ps1 -JoursInactivite 60

# Spécifier un fichier CSV différent
.\Invoke-LicenseOptimizer.ps1 -CsvPath "C:\data\licenses.csv"
```

**Résultat dans le terminal :**
=== M365 License Optimizer ===
Analyse des licences en cours...
[2026-05-12 23:50:00] [INFO] 12 utilisateur(s) analysé(s)
[2026-05-12 23:50:00] [WARNING] ⚠️ Compte inactif : David Petit (22€/mois)
[2026-05-12 23:50:00] [WARNING] ⚠️ Compte inactif : Frank Dubois (22€/mois)
[2026-05-12 23:50:00] [INFO] 💡 Licence surdimensionnée : Iris Laurent (E5 → E3)
[2026-05-12 23:50:00] [SUCCESS] Analyse terminée — Économies : 104€/mois
=== Analyse terminée ! ===
💰 Coût actuel      : 261€/mois
✅ Coût optimisé    : 157€/mois
💡 Économies        : 104€/mois (1248€/an)
🔴 Actions critiques : 3

---

## 📊 Aperçu du rapport HTML

Le rapport généré affiche :

- 🟢 **Bannière d'économies** : montant mensuel et annuel des économies potentielles
- 📊 **6 cartes de statistiques** : utilisateurs, coût actuel, coût optimisé, actions critiques, priorité haute, licences optimales
- 📋 **Tableau détaillé** avec pour chaque utilisateur :
  - Licence actuelle et coût mensuel
  - Statut du compte (Actif/Inactif)
  - Nombre de jours d'inactivité
  - Économie possible
  - Niveau de priorité (Critique, Haute, Moyenne, Faible, Optimal)
  - Recommandation d'action

### Niveaux de priorité

| Priorité | Condition | Action recommandée |
|----------|-----------|-------------------|
| 🔴 **Critique** | Compte inactif | Supprimer la licence |
| 🟠 **Haute** | Inactif > 90 jours | Vérifier l'utilisation |
| 🔵 **Moyenne** | E5 hors IT/Direction | Rétrograder vers E3 |
| ⚪ **Faible** | E3 pour RH | Rétrograder vers E1 |
| ✅ **Optimal** | Licence bien utilisée | Aucune action |

---

## 🔧 En production avec Microsoft Graph API

```powershell
# Connexion
Connect-MgGraph -Scopes "User.Read.All", "Directory.Read.All"

# Récupérer tous les utilisateurs et leurs licences
$users = Get-MgUser -All -Property DisplayName, UserPrincipalName, AssignedLicenses, SignInActivity

# Rétrograder une licence
Set-MgUserLicense -UserId "user@entreprise.fr" `
    -RemoveLicenses @("e3-sku-id") `
    -AddLicenses @{SkuId = "e1-sku-id"}

# Supprimer une licence
Set-MgUserLicense -UserId "user@entreprise.fr" `
    -RemoveLicenses @("licence-sku-id") `
    -AddLicenses @()
```

---

## 🛠️ Technologies utilisées

![PowerShell](https://img.shields.io/badge/PowerShell-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
![Microsoft 365](https://img.shields.io/badge/Microsoft_365-D83B01?style=for-the-badge&logo=microsoft-office&logoColor=white)
![Azure AD](https://img.shields.io/badge/Azure_AD-0078D4?style=for-the-badge&logo=microsoft-azure&logoColor=white)
![HTML5](https://img.shields.io/badge/HTML5-E34F26?style=for-the-badge&logo=html5&logoColor=white)
![CSV](https://img.shields.io/badge/CSV-217346?style=for-the-badge&logo=microsoft-excel&logoColor=white)

---

## 🔮 Évolutions prévues

- [ ] Connexion réelle à **Microsoft Graph API**
- [ ] Alertes automatiques par email pour les licences critiques
- [ ] Historique des analyses pour suivre les économies dans le temps
- [ ] Export PDF du rapport
- [ ] Dashboard interactif avec graphiques
- [ ] Intégration avec Power BI

---

## 👤 Auteur

**Riki Kamgang**
- 📧 rikikamgang@gmail.com
- 💼 [LinkedIn](https://linkedin.com/in/rikikamgang)
- 🐙 [GitHub](https://github.com/kamgangriki)
- 🎓 Mastère 2 Architecte Système Réseau et Sécurité — PMN Paris

---

## 📄 Licence

Ce projet est sous licence MIT — libre d'utilisation et de modification.
