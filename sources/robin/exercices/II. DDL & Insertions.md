## Exercices intégrés (multi-niveaux)

### Niveau 1 (tronc commun)

1. Créez les **4 tables** exactement comme dans le script DDL.
2. Insérez les **données minimales** proposées.
3. Exécutez les **requêtes de validation** et capturez les résultats.

### Niveau 2 (+)

1. Ajoutez deux **nouveaux articles** chez “Techno-Meca” (prix ≥ 0).
2. Créez un **3ᵉ bon** (numéro unique, date de mars 2019) chez “Dubois & Fils”, avec au moins 2 lignes dans `compo`.
3. Vérifiez que la contrainte `UNIQUE (id_bon, id_art)` empêche d’ajouter **deux fois** le même article sur un bon (testez !).

### Niveau 3 (++)

1. Testez l’intégrité : **tentez** de supprimer un `bon` qui possède des lignes `compo` (attendez-vous à un refus), puis supprimez-le **correctement** en supprimant d’abord ses lignes (ou montrez l’effet `ON DELETE CASCADE` si vous changez la FK).
2. Ajoutez une **contrainte métier** : un `delai` standard de 0 par défaut et **≥ 0**; faites un INSERT invalide pour observer l’erreur, puis corrigez.
3. Calculez le **top 3 des articles** par quantité totale commandée (GROUP BY + ORDER BY DESC + LIMIT 3).
