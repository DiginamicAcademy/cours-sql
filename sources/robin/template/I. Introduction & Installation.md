# Chapitre 01 — Introduction SGBDR & installation de l’environnement

## Objectifs du chapitre
- Comprendre l’essentiel d’un **SGBDR** (tables, PK/FK, 1FN→3FN).
- Installer un environnement local **MariaDB/MySQL** avec **phpMyAdmin** (via XAMPP).
- Créer une base `compta2` correctement configurée (**utf8mb4** + **InnoDB**), vérifier l’accès et importer un jeu de données d’essai.  
  _Repères SGBDR & normalisation inspirés des supports “Modélisation et types de bases”._ :contentReference[oaicite:0]{index=0}

## Prérequis
Aucun (public débutant). Un PC Windows/macOS/Linux avec droits d’installation.

## Durée indicative
1h30 – 2h (selon niveau du groupe).

## Livrables
- Une base `compta2` opérationnelle et encodée en `utf8mb4`.
- Un compte utilisateur applicatif local (non-root) avec les droits appropriés.
- Un import de jeu de données d’essai validé.

---

## Mise en place (résumé)
1) **Installer XAMPP** depuis _Apache Friends_, lancer **Apache** et **MySQL** via le **XAMPP Control Panel**, puis ouvrir **phpMyAdmin** : `http://localhost/phpmyadmin/`. :contentReference[oaicite:1]{index=1}  
2) **Créer la base** `compta2` (utf8mb4) et un **utilisateur local** dédié; appliquer les droits. :contentReference[oaicite:2]{index=2}  
3) **Vérifier** l’installation en important un petit jeu (`banque.sql`) et en exécutant 2–3 requêtes de test. :contentReference[oaicite:3]{index=3}

---

## Description pas-à-pas

### 1) Repères SGBDR utiles (5–10 min)
- Une base **relationnelle** stocke les données en **tables** (lignes = enregistrements, colonnes = attributs). **PK** = identifiant unique; **FK** = lien inter-tables. :contentReference[oaicite:4]{index=4}
- **Normalisation (1FN → 3FN)** : éviter redondance/anomalies en séparant les informations (exemples visuels dans le support). :contentReference[oaicite:5]{index=5}

> **À retenir** : pour 2 jours de SQL, on se limite aux principes concrets (PK/FK, 1→3FN) — le reste en annexe.

### 2) Installation XAMPP + phpMyAdmin (10–20 min)
- Téléchargez **XAMPP**, installez-le, ouvrez **XAMPP Control Panel**.  
  Démarrez **Apache** et **MySQL**, puis cliquez sur **Admin** (MySQL) pour ouvrir **phpMyAdmin**, accessible aussi via `http://localhost/phpmyadmin/`. :contentReference[oaicite:6]{index=6}

> **Astuce** : si MySQL ne démarre pas, vérifiez qu’aucun autre service n’occupe le port 3306 (ou changez-le dans la config).

### 3) Créer la base correctement (utf8mb4 + InnoDB) (10 min)
Ouvrez l’onglet SQL de phpMyAdmin et exécutez :
```sql
CREATE DATABASE IF NOT EXISTS compta2
  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE compta2;
````

* Pourquoi **utf8mb4** ? Meilleure couverture Unicode et tri correct via **collations** (`_ci` insensible à la casse) présentés dans votre support. 

### 4) Créer un utilisateur applicatif local (non-root) (5 min)

Dans l’onglet SQL :

```sql
CREATE USER 'cfa'@'localhost' IDENTIFIED BY 'cfa';
GRANT ALL PRIVILEGES ON compta2.* TO 'cfa'@'localhost';
FLUSH PRIVILEGES;
```

* Référence CREATE USER / GRANT issue de votre cours SQL. 

### 5) Importer un jeu de données test (10–15 min)

* Dans phpMyAdmin → **compta2** → **Importer** → choisissez `banque.sql` → Exécuter.
  Ce script crée deux tables (`client`, `compte`) et insère quelques lignes pour tester l’environnement. 

**Vérifier** : exécutez ces requêtes de contrôle :

```sql
SHOW TABLES;
SELECT COUNT(*) FROM client;
SELECT nom, prenom, ville FROM client ORDER BY nom;
```

> **Note** : le fichier `bon.sql` sera utilisé plus tard (TP d’insertion/commandes). Il suppose l’existence du schéma “magasin” (`fournisseur`, `article`, `bon`, `compo`) et ajoute des bons datés 2019-02 → 2019-06. 

---

## Pour aller plus loin (hors tronc commun)

* Pourquoi un **compte non-root** ? Sécurité : principe du moindre privilège (vous donnerez plus tard un compte “lecture seule” pour les TPs de consultation). 
* Rappel express **SGBDR vs NoSQL** : culture générale, pas évalué dans ce module. 

```