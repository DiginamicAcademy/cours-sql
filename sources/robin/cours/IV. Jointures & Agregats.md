# Chapitre 04 — SELECT (jointures & agrégats)

## Objectifs du chapitre
- Combiner des tables avec `INNER JOIN`, `LEFT JOIN` (et quand `RIGHT JOIN` peut dépanner). :contentReference[oaicite:0]{index=0}
- Calculer `COUNT / SUM / AVG / MIN / MAX`, utiliser `GROUP BY` et `HAVING` proprement. :contentReference[oaicite:1]{index=1}
- Résoudre des questions métier du type : *“prix total par bon de commande”, “nombre d’articles par bon”, “bons contenant des boulons”*. :contentReference[oaicite:2]{index=2}
- Poser les bases des requêtes plus avancées : auto-jointure, `EXISTS/NOT EXISTS`, agrégats mensuels. :contentReference[oaicite:3]{index=3}

## Prérequis
- Chap. 02 (schéma `fournisseur / article / bon / compo` créé et peuplé a minima).
- Chap. 03 (filtres, tris, `LIKE`, dates).

## Durée indicative
1h30 – 2h.

## Livrables
- Un fichier `tp04.sql` contenant toutes vos requêtes de ce chapitre. :contentReference[oaicite:4]{index=4}

---

## Mise en place (résumé)
1) Ouvrez **phpMyAdmin** (ou CLI) et placez-vous sur `compta2`.  
2) Créez/ouvrez `tp04.sql`. Les données complémentaires de commandes 2019-02 → 2019-06 sont disponibles dans `bon.sql`. :contentReference[oaicite:5]{index=5}

---

## Description pas-à-pas

### 1) Rappel du modèle (à mémoriser pour les jointures)
- `article.id_fou → fournisseur.id`  
- `bon.id_fou → fournisseur.id`  
- `compo.id_bon → bon.id` ; `compo.id_art → article.id`  
Ces clés guident nos `JOIN ... ON` (éviter l’ancienne syntaxe “virgules + WHERE”). Les jointures externes type `RIGHT JOIN` existent mais on privilégiera `LEFT JOIN` côté lisibilité. :contentReference[oaicite:6]{index=6}

### 2) Jointures de base (INNER / LEFT)
**Articles avec leur fournisseur, tri fournisseur A→Z puis prix décroissant**  
```sql
SELECT f.nom AS fournisseur, a.ref, a.designation, a.prix
FROM article a
JOIN fournisseur f ON a.id_fou = f.id
ORDER BY f.nom ASC, a.prix DESC;
````

*(exercice f du TP04, adapté)* 

**Articles vendus par “Dubois & Fils”**

```sql
SELECT a.ref, a.designation, a.prix
FROM article a
JOIN fournisseur f ON a.id_fou = f.id
WHERE f.nom = 'Dubois & Fils';
```



**Bons avec leurs lignes (compo) et articles**

```sql
SELECT b.numero, a.ref, a.designation, c.qte, a.prix
FROM bon b
JOIN compo c   ON c.id_bon = b.id
JOIN article a ON a.id     = c.id_art
ORDER BY b.numero, a.ref;
```

Point d’attention : sans `JOIN ... ON` correct, vous multipliez les lignes (produit cartésien). 

### 3) Agrégats, GROUP BY & HAVING (règle stricte)

**Total par bon de commande**

```sql
SELECT b.numero,
       ROUND(SUM(c.qte * a.prix), 2) AS total_bon
FROM bon b
JOIN compo c   ON c.id_bon = b.id
JOIN article a ON a.id     = c.id_art
GROUP BY b.numero
ORDER BY b.numero;
```

**Rappel** : toute colonne affichée qui n’est pas agrégée doit être listée dans le `GROUP BY`. Évitez la tolérance “MySQL historique” qui mélange des colonnes non agrégées ; tenez-vous à la règle standard. 

**Filtrer sur l’agrégat avec HAVING** — *bons contenant > 25 articles*

```sql
SELECT b.numero, SUM(c.qte) AS nb_articles
FROM bon b
JOIN compo c ON c.id_bon = b.id
GROUP BY b.numero
HAVING SUM(c.qte) > 25
ORDER BY nb_articles DESC;
```

`HAVING` filtre **après** agrégation (ne pas confondre avec `WHERE`). 

**Moyenne des prix par fournisseur**

```sql
SELECT f.nom, ROUND(AVG(a.prix), 2) AS prix_moyen
FROM fournisseur f
JOIN article a ON a.id_fou = f.id
GROUP BY f.nom
ORDER BY prix_moyen DESC;
```

(exercices h, i) 

### 4) Jointures + texte (cas “boulon”)

**Bons qui contiennent des *boulons*** (via `LIKE`)

```sql
SELECT DISTINCT b.numero
FROM bon b
JOIN compo c   ON c.id_bon = b.id
JOIN article a ON a.id     = c.id_art
WHERE a.designation LIKE '%boulon%';
```

Variante avec le **fournisseur associé** en plus (exercice l). 

### 5) Dates & agrégats temporels

**Bons entre le 01/03/2019 et le 05/04/2019 12h00**

```sql
SELECT b.numero, b.date_cmde
FROM bon b
WHERE b.date_cmde BETWEEN '2019-03-01' AND '2019-04-05 12:00:00'
ORDER BY b.date_cmde;
```

(les dates du jeu figurent dans `bon.sql`) 

**Dépenses du mois d’avril (2019)**

```sql
SELECT YEAR(b.date_cmde) AS annee, MONTH(b.date_cmde) AS mois,
       ROUND(SUM(c.qte * a.prix), 2) AS total_mensuel
FROM bon b
JOIN compo c   ON c.id_bon = b.id
JOIN article a ON a.id     = c.id_art
WHERE YEAR(b.date_cmde)=2019 AND MONTH(b.date_cmde)=4
GROUP BY YEAR(b.date_cmde), MONTH(b.date_cmde);
```

(exercices p puis “plus difficiles” b) 

### 6) Requêtes “plus avancées” à connaître

* **Auto-jointure** : *articles de même désignation mais fournisseurs différents*. 
* **Bons sans article** : `NOT EXISTS` ou `LEFT JOIN ... WHERE compo.id IS NULL`. 
* **Table dérivée (“table virtuelle”)** : joindre une requête comme si c’était une table. 

---

## Exercices intégrés (multi-niveaux)

### Niveau 1 (tronc commun)

1. **Lister** `fournisseur, ref, designation, prix` en joignant `article ↔ fournisseur`, tri **fournisseur A→Z** puis **prix DESC**. 
2. Lister les **articles “Dubois & Fils”**. 
3. Afficher, pour chaque **bon**, ses **lignes** (ref, désignation, qte, prix).
4. Calculer la **moyenne des prix** des articles de “Dubois & Fils”, puis **par fournisseur**. 

### Niveau 2 (+)

1. **Bons contenant des “boulons”** (numéro → puis numéro + nom du fournisseur). 
2. **Total par bon** (somme des `qte*prix`) puis **nombre d’articles par bon**. 
3. Lister les **bons avec plus de 25 articles** (`HAVING`). 
4. **Dépense totale d’avril 2019** (agrégat mensuel ciblé). 

### Niveau 3 (++)

1. **Auto-jointure** : articles ayant **la même désignation** mais **des fournisseurs différents** (afficher `designation`, `f1.nom`, `f2.nom`). 
2. **Bons sans article** : proposer deux solutions (**`NOT EXISTS`** et **`LEFT JOIN`** filtré sur `IS NULL`) et expliquer la différence. 
3. **Prix moyen des bons par fournisseur** (moyenne des totaux de bons groupés par fournisseur). 
4. **Table dérivée** : calculez d’abord le total par bon dans une sous-requête, puis joignez-la au fournisseur pour obtenir un tableau “fournisseur / n° bon / total”. 

---

## Pour aller plus loin (hors tronc commun)

* **EXPLAIN** + **index** pour comprendre l’impact de vos jointures et agrégats (aperçu au prochain chapitre). 
* **Vues** pour encapsuler “total par bon” ou “dépenses par mois”.
* **Fenêtres** (si MySQL 8+) : cumuls et classements sans regrouper.

```