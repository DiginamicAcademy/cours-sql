## Exercices intégrés (multi-niveaux)

### Niveau 1 (tronc commun)

1. **Sécurisez** : pour chaque action (`UPDATE`/`DELETE`), utilisez le **gabarit transactionnel** (SELECT de contrôle → `UPDATE/DELETE` → contrôle → `COMMIT/ROLLBACK`). 
2. TP05 a–b : minuscules/MAJUSCULES de `designation` selon le critère. 
3. TP05 c : −10% pour **articles jamais commandés** (version `NOT EXISTS`). 
4. TP06 : supprimer `compo` puis `bon` d’**avril 2019** (2-étapes). 

### Niveau 2 (+)

1. TP05 d : **doubler** `qte` pour “Française d’Imports” avec `UPDATE ... JOIN`. 
2. TP05 e : supprimer le texte **entre parenthèses** dans `designation` (version `SUBSTRING`/`LOCATE`). 
3. TP06 (variante) : si votre FK est en **`ON DELETE CASCADE`**, montrez la **version 1-étape** et vérifiez que `compo` est bien vidé pour les bons supprimés. 

### Niveau 3 (++)

1. **DELETE ... JOIN** : supprimez **en une seule requête** les lignes `compo` liées aux bons **avant** mars 2019 (puis ROLLBACK 😉).
2. **Mise à jour conditionnelle** : appliquez −5% supplémentaires **uniquement** aux articles de fournisseurs dont **aucun bon** en 2019 n’atteint `total_bon > 100` (nécessite sous-requête de total par bon, puis `NOT EXISTS`). 
3. **Audit** : créez une table `log_action (ts, action, nb_lignes)` et insérez-y, après chaque `COMMIT`, le type d’action et `ROW_COUNT()` pour tracer vos opérations.