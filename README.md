# README – Script de création de comptes Active Directory

## 📌 Description

Ce script PowerShell permet la **création sécurisée de comptes Active Directory** sur **Windows Server (AD on-prem)**.

Il supporte :

* la **création interactive** d’un utilisateur
* la **création en masse via fichier CSV**
* l’**ajout optionnel à des groupes AD**
* un **mode simulation (protégé)** par défaut
* un **mode production volontaire et sécurisé**
* un **logging complet** de toutes les actions

---

## 🧠 Principes de sécurité

⚠️ **IMPORTANT**

* Le script est en **mode simulation (`WhatIf`) par défaut**
* **Aucune modification AD réelle** n’est effectuée sans action explicite
* Le mode production nécessite :

  * le paramètre `-Prod`
  * une confirmation humaine (`CREER`)
* **Toutes les actions sont loguées** dans `C:\Temp`

👉 Ce design évite toute modification accidentelle de l’Active Directory.

---

## 🧩 Fonctionnalités principales

* Génération automatique du `SamAccountName` et de l’UPN
* Deux formats de login :

  * `p.nom`
  * `[YourDomain].pnom`
* Gestion automatique des doublons (`j.dupont`, `j.dupont1`, `j.dupont2`, etc.)
* Sélection interactive des groupes avec filtrage
* Ajout aux groupes via **UPN** (robuste et fiable)
* Création interactive ou en masse (CSV)
* Logs horodatés détaillés

---

## 📁 Logs

Les logs sont stockés dans :

```
C:\Temp\AD_Creation_Log_YYYYMMDD_HHMMSS.txt
```

Ils contiennent :

* les utilisateurs traités
* les logins générés
* les groupes ciblés
* les actions simulées ou réelles
* les erreurs éventuelles

---

## ▶️ Exécution du script

### 🔒 Mode simulation (par défaut – recommandé)

```powershell
.\AD.ps1
```

* Aucun compte n’est créé
* Aucun groupe n’est modifié
* Idéal pour les tests et validations

---

### 🚨 Mode PRODUCTION (création réelle)

```powershell
.\AD.ps1 -Prod
```

Le script demandera explicitement :

```
⚠️ MODE PRODUCTION ACTIVÉ ⚠️
Tapez CREER pour continuer
```

👉 Sans cette confirmation, **rien ne sera exécuté**.

---

## 🧑‍💻 Mode 1 – Création interactive

* Saisie manuelle du prénom / nom
* Choix du format de login
* Sélection optionnelle des groupes AD
* Création simulée ou réelle selon le mode

---

## 📄 Mode 2 – Création en masse (CSV)

### Format du fichier CSV

```csv
Prenom,Nom,FormatLogin,Groupes
Jean,Dupont,1,Change_Control_RO;VPN_Users
Marie,Martin,2,HR_Read;SharePoint_Users
```

* `FormatLogin` : `1` ou `2`
* `Groupes` : noms exacts des groupes AD, séparés par `;`
* Les groupes sont optionnels

### Lancement

```powershell
.\AD.ps1
```

Puis choisir le **mode 2** dans le menu.

---

## 🧱 Prérequis techniques

* Windows Server avec AD DS
* Module PowerShell **ActiveDirectory**
* Droits suffisants pour :

  * créer des comptes utilisateurs
  * ajouter des membres à des groupes
* Accès en écriture à `C:\Temp`

---

## ⚙️ Paramètres importants dans le script

| Élément           | Description                                          |
| ----------------- | ---------------------------------------------------- |
| `-Prod`           | Active le mode production                            |
| `WhatIf`          | Simulation des actions AD                            |
| `YourDomain`      | Domaine AD / mail (à adapter si besoin)              |
| `OU=Utilisateurs` | OU cible par défaut                                  |
| Mot de passe      | Défini dans le script (à changer selon la politique) |

---

## 🛡️ Bonnes pratiques recommandées

* Toujours tester **sans `-Prod`**
* Vérifier les logs avant un passage en production
* Ne jamais retirer `-WhatIf` manuellement
* Utiliser le CSV pour les créations en masse
* Versionner le script (Git recommandé)

---

## 📈 Évolutions possibles

* Rapport CSV de preview
* Désactivation automatique des comptes à date
* Affectation d’OU dynamique
* Génération de comptes prestataires
* Interface graphique (GUI)
* Rollback partiel en cas d’erreur en bulk

---

## 👤 Auteur / Maintenance

Créé par **Maelan SARRAZIN | Foxsecu**
Script conçu pour un usage **administration AD sécurisé**.
Toute modification impactant la création réelle doit être **testée en mode simulation**.
