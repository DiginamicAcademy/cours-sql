# Chapitre 02 — Schéma relationnel propre (DDL) & premières insertions

## Objectifs du chapitre
- Concevoir un **schéma SQL propre** à partir du MCD (fournisseur, article, bon, compo).
- Créer la base et les tables avec **PK/UK/FK**, **types adaptés**, **utf8mb4** et **InnoDB**.
- Insérer des **données de test** et vérifier l’intégrité (jointures, contraintes).
- Préparer le terrain pour les chapitres SELECT & mises à jour.

## Prérequis
- Chapitre 01 installé (XAMPP/MariaDB/MySQL + phpMyAdmin) et base `compta2` existante.

## Durée indicative
1h30 – 2h.

## Livrables
- Script **DDL** de création complète (`compta2_ddl.sql`).
- Script **INSERT** minimal (`compta2_seed.sql`).
- Captures/exports prouvant les contrôles d’intégrité (SELECT de vérif).

---

## Mise en place (résumé)
1) Ouvrir **phpMyAdmin** (ou le client CLI) et se placer sur `compta2`.  
2) Exécuter le script **DDL** ci-dessous (ou l’enregistrer puis l’importer).  
3) Exécuter le script **INSERT** minimal.  
4) Lancer les **requêtes de validation**.

---

## Description pas-à-pas

### 1) Règles rapides de nommage
- Tables au **singulier** (`fournisseur`, `article`, `bon`, `compo`).  
- PK nommées `id`. FK nommées `id_<table ciblée>` (ex. `id_fou`, `id_art`, `id_bon`).  
- snake_case pour colonnes (`date_cmde`, `qte`), **sans accents**.

### 2) Création (ou vérification) de la base en `utf8mb4`
```sql
CREATE DATABASE IF NOT EXISTS compta2
  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE compta2;
````

### 3) DDL propre : tables + contraintes + index (MCD “achats”)

```sql
-- Fournisseurs
CREATE TABLE IF NOT EXISTS fournisseur (
  id   INT AUTO_INCREMENT PRIMARY KEY,
  nom  VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Articles
CREATE TABLE IF NOT EXISTS article (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  ref         VARCHAR(13)  NOT NULL UNIQUE,
  designation VARCHAR(255) NOT NULL,
  prix        DECIMAL(7,2) NOT NULL CHECK (prix >= 0),
  id_fou      INT NOT NULL,
  CONSTRAINT fk_article_fou FOREIGN KEY (id_fou)
    REFERENCES fournisseur(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Bons de commande
CREATE TABLE IF NOT EXISTS bon (
  id        INT AUTO_INCREMENT PRIMARY KEY,
  numero    INT       NOT NULL UNIQUE,
  date_cmde DATETIME  NOT NULL,
  delai     INT       NOT NULL CHECK (delai >= 0),
  id_fou    INT       NOT NULL,
  CONSTRAINT fk_bon_fou FOREIGN KEY (id_fou)
    REFERENCES fournisseur(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Composition des bons (lignes d’articles)
CREATE TABLE IF NOT EXISTS compo (
  id      INT AUTO_INCREMENT PRIMARY KEY,
  id_art  INT NOT NULL,
  id_bon  INT NOT NULL,
  qte     INT NOT NULL CHECK (qte > 0),
  UNIQUE KEY uq_compo (id_bon, id_art),
  CONSTRAINT fk_compo_art FOREIGN KEY (id_art)
    REFERENCES article(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_compo_bon FOREIGN KEY (id_bon)
    REFERENCES bon(id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Index utiles (pédagogiques)
CREATE INDEX idx_article_id_fou ON article(id_fou);
CREATE INDEX idx_bon_id_fou     ON bon(id_fou);
CREATE INDEX idx_compo_id_bon   ON compo(id_bon);
```

> 💡 **Compatibilité** : si votre version ne supporte pas `CHECK`, supprimez les clauses `CHECK(...)` (l’intégrité restera couverte par les types/FK).

### 4) Jeux d’insertion minimal (données de test)

```sql
-- Fournisseurs (exemples cohérents pour les TPs)
INSERT INTO fournisseur (nom) VALUES
  ('Dubois & Fils'),
  ('Française d’Imports'),
  ('Techno-Meca');

-- Articles
INSERT INTO article (ref, designation, prix, id_fou) VALUES
  ('BOL-0001', 'Boulon M6 x 20', 0.12, 1),
  ('BOL-0002', 'Boulon M8 x 30', 0.18, 1),
  ('RON-0100', 'Rondelle M6',   0.05, 2),
  ('ECRO-020', 'Écrou M8',      0.10, 2),
  ('VIS-0300', 'Vis tête fraisée 4x20', 0.22, 3);

-- Bons
INSERT INTO bon (numero, date_cmde, delai, id_fou) VALUES
  (20190011, '2019-02-05 10:15:00', 7, 1),
  (20190012, '2019-03-12 09:00:00', 5, 2);

-- Composition des bons
-- Bon 20190011 (Dubois & Fils)
INSERT INTO compo (id_art, id_bon, qte) VALUES
  ((SELECT id FROM article WHERE ref='BOL-0001'),
   (SELECT id FROM bon WHERE numero=20190011), 200),
  ((SELECT id FROM article WHERE ref='RON-0100'),
   (SELECT id FROM bon WHERE numero=20190011), 200);

-- Bon 20190012 (Française d’Imports)
INSERT INTO compo (id_art, id_bon, qte) VALUES
  ((SELECT id FROM article WHERE ref='BOL-0002'),
   (SELECT id FROM bon WHERE numero=20190012), 150),
  ((SELECT id FROM article WHERE ref='ECRO-020'),
   (SELECT id FROM bon WHERE numero=20190012), 150);
```

### 5) Requêtes de validation (rapides)

```sql
-- Contrôle du schéma
SHOW TABLES;
SHOW CREATE TABLE compo;

-- Vérifier les FK (jointures simples)
SELECT b.numero, b.date_cmde, f.nom AS fournisseur
FROM bon b JOIN fournisseur f ON b.id_fou = f.id;

SELECT a.ref, a.designation, a.prix, f.nom AS fournisseur
FROM article a JOIN fournisseur f ON a.id_fou = f.id;

-- Vérifier la compo (lignes d’un bon avec prix total)
SELECT b.numero,
       a.ref, a.designation, c.qte, a.prix,
       ROUND(c.qte * a.prix, 2) AS total_ligne
FROM compo c
JOIN bon b      ON c.id_bon = b.id
JOIN article a  ON c.id_art = a.id
ORDER BY b.numero, a.ref;

-- Total par bon
SELECT b.numero,
       ROUND(SUM(c.qte * a.prix), 2) AS total_bon
FROM compo c
JOIN bon b     ON c.id_bon = b.id
JOIN article a ON c.id_art = a.id
GROUP BY b.numero
ORDER BY b.numero;
```

---

## Pour aller plus loin (hors tronc commun)

* Ajouter une **vue** `v_bons_totaux(numero, date_cmde, fournisseur, total_bon)` basée sur la requête “total par bon”.
* Discuter **des index** : où en mettre d’autres ? (ex. `numero`, `ref` déjà uniques → implicitement indexés).
* Préparer l’**import `bon.sql`** (série de commandes étalées sur 2019-02 → 2019-06) pour alimenter les prochains TPs SELECT.
