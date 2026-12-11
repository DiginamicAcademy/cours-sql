
## Exercices intégrés (multi-niveaux)

### Niveau 1 (tronc commun)
1) **Lister** toutes les colonnes des articles.  
2) Afficher `ref` et `designation` des articles **de plus de 2 €**.  
3) Afficher les articles **entre 2 et 6.25 €** (version opérateurs puis `BETWEEN`).  
4) Trier les articles par **prix décroissant**.  
5) Afficher les articles **dont le fournisseur est** “Française d’Imports”.  
6) Afficher les **bons** passés **du 01/02/2019 au 30/04/2019**. :contentReference[oaicite:19]{index=19}

### Niveau 2 (+)
1) Même recherche fournisseur avec **`IN`** pour “Française d’Imports” **ou** “Dubois & Fils”.  
2) Version négative : **exclure** ces deux fournisseurs (`NOT IN`).  
3) Rechercher les articles dont la **désignation contient** “boulon”.  
4) Lister les fournisseurs **sans doublon** (utilisez `DISTINCT`). :contentReference[oaicite:20]{index=20}

### Niveau 3 (++)
1) Requêtes textes **insensibles à la casse** : comparez les résultats de `LIKE 'SACHET'` vs `LIKE 'sachet'` selon votre collation. Expliquez. :contentReference[oaicite:21]{index=21}  
2) Paginer : prix décroissant, **de la 6ᵉ à la 10ᵉ** ligne (`LIMIT ... OFFSET ...`). :contentReference[oaicite:22]{index=22}  
3) Détecter les **valeurs NULL** (si vous en avez dans vos données tests) puis les **exclure** proprement (`IS [NOT] NULL`). :contentReference[oaicite:23]{index=23}