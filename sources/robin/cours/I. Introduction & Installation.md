![logo diginamic](../img/logo-diginamic.png)

<br>

# **I. Introduction & Installation**

Un **SGBDR** est un logiciel qui stocke et organise les données sous forme **relationnelle** : des **tables** reliées entre elles, que l’on manipule avec le langage **SQL**. Les tables est composées de **colonnes** et de **lignes**. Chaque ligne est identifiée de manière unique par une **clé primaire**. Les relations entre tables sont assurées par des **clés étrangères** qui **référencent la clé primaire** d’une autre table. Des **contraintes d’intégrité** restreignent les valeurs autorisées et empêchent les incohérences. La **normalisation** est une **méthode de conception du schéma** qui vise à réduire la redondance et les anomalies.

<br>

## <u>**Sommaire**</u>

* [Qu'est-ce qu'un SGBDR](#quest-ce-quun-sgbdr)
* [Installation de XAMPP](#installation-de-xampp)
* [Créer la base correctement (utf8mb4 + InnoDB)](#créer-la-base-correctement-utf8mb4--innodb)
* [Créer un utilisateur applicatif local (non-root)](#créer-un-utilisateur-applicatif-local-non-root)
* [Importer un jeu de données test](#importer-un-jeu-de-données-test)
* [Pour aller plus loin](#pour-aller-plus-loin)

<div style="page-break-after: always;"></div>

## **<u>Glossaire</u>**

> **Table**

Structure composée de **colonnes** (aussi appelées *attributs* ou *champs*) et de **lignes** (aussi appelées *enregistrements*, *tuples*).

_Exemple : la table `customer` peut avoir les colonnes `customer_id`, `first_name`, `last_name`, `country`._

![Table](../img/sql_table.png)

> **Clé primaire** (PK, *Primary Key*) & **Clé étrangère** (FK, *Foreign Key*)

La **PK** et **FK** sont des colonnes qui ont des rôles cruciaux dans la **structuration** et la **recherche** des données :
- La PK identifie **de manière unique** chaque ligne d’une table.
- La FK **référence** la PK d’une autre table pour assurer l’**intégrité référentielle**.

![PK FK example](../img/PK_FK_example.svg)

Ces clées sont donc les **clés de voûte** de toutes **architecture relationnelles** et permettent de **lier** les données entre elles.

_**Exemple PK :** La colonne `country_id` dans `country` et `city_id`  dans `city` sont des PK._  

_**Exemple FK :** la colonne `country_id` de la table `city` fait référence à des données dans la colonen `country_id` de la table `city`. Cela permet de faire le lien entre les tables._


<br>

> **Contraintes d’intégrité**

Règles imposées par la base pour garantir la qualité des données.

_Exemples :_
* `NOT NULL` (valeur obligatoire),
* `UNIQUE` (absence de doublon),
* `CHECK (condition)` (contrainte métier, ex. `prix >= 0`).

<div style="page-break-after: always;"></div>

> **Cardinalités** (relations entre tables)

* **1—N** (*un-à-plusieurs*) : un fournisseur a plusieurs articles, un article appartient à un seul fournisseur.
* **N—N** (*plusieurs-à-plusieurs*) : un bon de commande contient plusieurs articles et un article peut apparaître sur plusieurs bons → on passe par une **table d’association** (ex. `compo` avec `id_bon`, `id_art`, `qte`).

<br>

> **Normalisation**

Méthode pour structurer les données et **réduire la redondance**.

* **1FN** (*Première forme normale*) : chaque colonne contient une valeur **atomique** (pas de liste, pas de colonne “valeurs1;valeurs2”).
* **2FN** : en présence d’une **PK composite**, aucun attribut non-clé ne doit dépendre **d’une seule partie** de la clé (pas de dépendance partielle).
* **3FN** : aucun attribut non-clé ne dépend d’un **autre attribut non-clé** (pas de dépendance transitive).



> Exemple simplifié : si `bon` stocke `id_fou` **et** `nom_fournisseur`, ce dernier dépend de `id_fou` (transitif) ⇒ **à enlever** de `bon` pour éviter les incohérences, et le récupérer via une **jointure** avec `fournisseur`.
>
> <br>

> [!image] 🖼️ **Placeholder**
> Diagramme relationnel minimal à insérer :
> **fournisseur** (id, nom) **1—N** **article** (id, ref, designation, prix, id_fou) ;
> **bon** (id, numero, date_cmde, delai, id_fou) **1—N** **compo** (id, id_art, id_bon, qte) ;
> **article** **N—N** **bon** au travers de **compo**. <br>

> [!info] **ACID, moteur InnoDB & transactions**
> Les SGBDR garantissent, via le moteur **InnoDB**, des propriétés **ACID** :
> **A**tomacité (tout ou rien), **C**ohérence (contraintes respectées), **I**solation (transactions indépendantes), **D**urabilité (données persistées).
> Vous en profiterez plus tard lors des **mises à jour/suppressions sécurisées** (transactions). <br>

<div style="page-break-after: always;"></div>

## **Installation de XAMPP**

---

**XAMPP** fournit rapidement un environnement local : **Apache** (serveur web), **MariaDB** (SGBDR), **PHP** et des outils comme **phpMyAdmin** (interface web d’administration).
**phpMyAdmin** permet d’exécuter des requêtes SQL, créer des bases, tables, utilisateurs et importer des scripts – utile pour débuter et **rassurant** pour un public non-informaticien. <br>

**Étapes guidées (texte de cours)**

1. **Télécharger** XAMPP (Windows/macOS/Linux) depuis le site officiel.
2. **Installer** XAMPP et ouvrir le **XAMPP Control Panel**.
3. **Démarrer** les services **Apache** et **MySQL/MariaDB** : le voyant doit passer au **vert**.
4. **Accéder** à **phpMyAdmin** : bouton **Admin** (colonne MySQL) ou via l’URL `http://localhost/phpmyadmin/`.
5. **Contrôler** l’accès : le tableau de bord de phpMyAdmin doit s’afficher avec le menu “Bases de données”.

   <br>

> [!warning] **Dépannage—MySQL ne démarre pas**
>
> * Le port **3306** est peut-être déjà occupé (ancien service MySQL, Workbench Server). Arrêtez l’autre service ou changez de port.
> * Sous Windows/macOS, lancez XAMPP avec des **droits suffisants**.
>
>   <br>

> [!tip] **Alternative pour avancés**
> Installer **MariaDB** “natif” + **HeidiSQL** (Windows) ou **MySQL Workbench**, ou utiliser directement le **client CLI** `mysql`. <br>

> [!image] 🖼️ **Placeholders d’images**
>
> * Capture : panneau XAMPP (Apache + MySQL en vert).
> * Capture : accueil phpMyAdmin dans le navigateur.
>
>   <br>

<div style="page-break-after: always;"></div>

## **Créer la base correctement (utf8mb4 + InnoDB)**

---

**Encodage & collation**. Pour gérer correctement les **accents**, symboles et émojis, on choisit **UTF-8 complet** côté MySQL/MariaDB : c’est **`utf8mb4`**.
La **collation** (ex. `utf8mb4_general_ci`) précise les règles de comparaison/tri : `_ci` = **case-insensitive** (insensible à la casse), utile pour des recherches “naturelles”.
**InnoDB** est le **moteur** de stockage par défaut : il apporte transactions, verrous, clés étrangères (FK) et performance générale. <br>

**Script à exécuter dans phpMyAdmin → onglet SQL :**

```sql
CREATE DATABASE IF NOT EXISTS compta2
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

USE compta2;
```

**Ce que fait ce script :**

* **Crée** la base `compta2` si elle n’existe pas, avec **utf8mb4** et une collation “générale” insensible à la casse.
* **Positionne** votre session sur `compta2` (`USE`).

  <br>

> [!info] **Collations—quel choix ?**
> `utf8mb4_general_ci` est souvent **assez** pour débuter.
> Pour des tris linguistiquement plus fins, préférez parfois `utf8mb4_unicode_ci` (plus coûteux mais plus “linguistique”). <br>

> [!bug] **Signes d’un mauvais encodage**
> Caractères “�”, accents brisés, tris aberrants → la base ou les tables ne sont **pas** en `utf8mb4`. Recréez la base **puis** les tables. <br>

> [!image] 🖼️ **Placeholder**
> Capture : onglet SQL de phpMyAdmin avec le `CREATE DATABASE` exécuté (message “requête OK”). <br>

<div style="page-break-after: always;"></div>

## **Créer un utilisateur applicatif local (non-root)**

---

**Pourquoi éviter `root` ?** Par **sécurité** (principe du moindre privilège) et **pédagogie** : on s’habitue à travailler avec un compte adapté au périmètre de l’application.
Ici, on crée un **utilisateur local** `cfa` réservé à la base `compta2`. <br>

**Script à exécuter (toujours dans `compta2`) :**

```sql
CREATE USER 'cfa'@'localhost' IDENTIFIED BY 'cfa';
GRANT ALL PRIVILEGES ON compta2.* TO 'cfa'@'localhost';
FLUSH PRIVILEGES;
```

**Ce que fait ce script :**

* **Crée** un utilisateur local `cfa` avec mot de passe `cfa`.
* **Accorde** tous les privilèges **sur la base `compta2` uniquement**.
* **Actualise** les privilèges immédiatement.

  <br>

> [!tip] **Vérifier la connexion**
> Déconnectez‐vous de phpMyAdmin et reconnectez-vous avec `cfa / cfa`.
> En ligne de commande : `mysql -u cfa -p`, puis `USE compta2;`. <br>

> [!image] 🖼️ **Placeholder**
> Capture : écran de connexion phpMyAdmin (login `cfa`). <br>

<div style="page-break-after: always;"></div>

## **Importer un jeu de données test**

---

**But** : vérifier que l’environnement fonctionne **de bout en bout** (import, lecture).
Le script `banque.sql` crée deux tables **exemple** (`client`, `compte`) et insère quelques données. <br>

**Procédure dans phpMyAdmin :**

1. Sélectionnez la base **`compta2`**.
2. Onglet **Importer** → choisir le fichier **`banque.sql`** → **Exécuter**.
3. Ouvrez l’onglet **SQL** et testez :

```sql
SHOW TABLES;

SELECT COUNT(*) AS nb_clients FROM client;

SELECT nom, prenom, ville
FROM client
ORDER BY nom;
```

Si les requêtes retournent des résultats **cohérents**, l’environnement est prêt pour la suite du cours. <br>

> [!info] **Et `bon.sql` ?**
> Vous l’utiliserez plus tard pour le module *Achats* (`fournisseur`, `article`, `bon`, `compo`) avec des **dates 2019-02 → 2019-06**. Il sert aux chapitres **SELECT**, **jointures/agrégats** et **mises à jour/suppressions**. <br>

> [!image] 🖼️ **Placeholder**
> Capture : résultat de `SHOW TABLES;` affichant `client` et `compte`. <br>

<div style="page-break-after: always;"></div>

## **Pour aller plus loin**

---

* **MySQL Workbench / HeidiSQL** : refaire toutes les étapes (connexion, scripts, import) pour se familiariser avec d’autres outils.
* **Docker** : lancer un couple `mariadb` + `phpmyadmin` avec *docker-compose* et reproduire le chapitre (utile en entreprise).
* **Sécurité** : créer un compte **lecture seule** (ex. `lecteur`) avec `GRANT SELECT` uniquement et vérifier qu’un `INSERT` **échoue**.

  <br>

> [!quote] **Défi (facultatif)**
>
> Écrire, en 5 lignes, la différence entre `DATETIME` et `TIMESTAMP` en MySQL/MariaDB (stockage, fuseau, conversion).