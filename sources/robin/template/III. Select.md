# Chapitre 03 — SELECT (bases) : lire, filtrer, trier

## Objectifs du chapitre
- Savoir **lire** des données avec `SELECT` : choix de colonnes, alias, `DISTINCT`. :contentReference[oaicite:0]{index=0}
- Appliquer des **filtres** avec `WHERE` : opérateurs de comparaison, logiques, `IN`, `BETWEEN`, `LIKE`, gestion de `NULL`. :contentReference[oaicite:1]{index=1}
- **Trier** les résultats avec `ORDER BY`, limiter avec `LIMIT`. :contentReference[oaicite:2]{index=2}
- Manipuler **dates et nombres** sans pièges.

## Prérequis
- Chap. 01 (environnement prêt) & Chap. 02 (tables `fournisseur`, `article`, `bon`, `compo` remplies a minima).

## Durée indicative
1h30 – 2h.

## Livrables
- Un fichier `tp03.sql` contenant toutes vos requêtes du chapitre. :contentReference[oaicite:3]{index=3}

---

## Mise en place (résumé)
1) Ouvrez **phpMyAdmin** ou le client **mysql**, positionnez-vous sur `compta2`.  
2) Créez/ouvrez `tp03.sql` pour stocker vos requêtes. :contentReference[oaicite:4]{index=4}

---

## Description pas-à-pas

### 1) Lire des colonnes (sélection simple)
- Lire toutes les colonnes d’une table :  
  `SELECT * FROM article;`  — utile en exploration, à éviter en prod. :contentReference[oaicite:5]{index=5}
- Lire des colonnes choisies + alias lisibles :  
  `SELECT ref AS code, designation AS libelle FROM article;` :contentReference[oaicite:6]{index=6}
- Supprimer les doublons :  
  `SELECT DISTINCT nom FROM fournisseur;` :contentReference[oaicite:7]{index=7}

### 2) WHERE : opérateurs de comparaison & logiques
- Comparaisons : `=`, `<>`/`!=`, `<`, `<=`, `>`, `>=`.  
- Logiques : `AND`, `OR`, `NOT` (+ parenthèses pour lever toute ambiguïté).  
  Exemple :  
  `SELECT * FROM article WHERE prix >= 2 AND prix <= 6.25;` :contentReference[oaicite:8]{index=8}
- **IN** (liste de valeurs) et **BETWEEN** (bornes inclusives) :  
  `SELECT * FROM article WHERE prix BETWEEN 2 AND 6.25;` :contentReference[oaicite:9]{index=9}  
  `SELECT * FROM fournisseur WHERE nom IN ('Française d’Imports','Dubois & Fils');` :contentReference[oaicite:10]{index=10}

### 3) LIKE : recherche textuelle
- `%` = n’importe quelle séquence ; `_` = un seul caractère.  
  `SELECT * FROM article WHERE designation LIKE '%boulon%';` :contentReference[oaicite:11]{index=11}
- Sensibilité casse/accents : dépend **collation** (`_ci` insensible à la casse, `_bin` sensible). Pour des tris/LIKE “naturels”, utilisez `utf8mb4` + collation `_ci`. :contentReference[oaicite:12]{index=12}

### 4) NULL : à part
- `= NULL` **ne marche pas** ; utilisez `IS NULL` / `IS NOT NULL`.  
  `SELECT * FROM article WHERE designation IS NOT NULL;` :contentReference[oaicite:13]{index=13}

### 5) ORDER BY : trier un ou plusieurs critères
- `ASC` (par défaut) / `DESC`.  
  `SELECT ref, prix FROM article ORDER BY prix DESC;` :contentReference[oaicite:14]{index=14}
- Tri multiple :  
  `SELECT * FROM article ORDER BY id_fou ASC, prix DESC;` :contentReference[oaicite:15]{index=15}

### 6) LIMIT (et OFFSET) : contrôler le volume
- `SELECT * FROM article ORDER BY prix DESC LIMIT 5;`  
- `SELECT * FROM article ORDER BY prix DESC LIMIT 5 OFFSET 5;`  
  *(pratique pour paginer vos résultats).* :contentReference[oaicite:16]{index=16}

### 7) Dates & intervalles (DATETIME)
- Intervalles inclusifs avec `BETWEEN` ou bornes explicites :  
  `SELECT * FROM bon WHERE date_cmde BETWEEN '2019-02-01' AND '2019-04-30 23:59:59';` :contentReference[oaicite:17]{index=17}
- Pensez au format `YYYY-MM-DD HH:MM:SS` en SQL. :contentReference[oaicite:18]{index=18}

---

## Pour aller plus loin (hors tronc commun)
- `REGEXP` pour des recherches plus fines.  
- Préparer la suite : **JOIN** et **agrégats** (chapitre suivant), où l’on combinera des tables et calculera totaux/moyennes. :contentReference[oaicite:29]{index=29}
```