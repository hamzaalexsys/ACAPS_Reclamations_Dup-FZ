-- Test case: Réclamation directe vs Avocat avec même descriptif
-- Scénario: Une personne fait une réclamation, puis son avocat fait la même

-- 1. RÉCLAMANT DIRECT (Partie lésée = lui-même)
INSERT INTO reclamant.reclamant (
    id, nom, prenom, adresse_email, adresse_postale, 
    numero_piece_identite, numero_telephone,
    type_piece_identite_id, partie_lesee_id, qualite_reclamant_id
) VALUES (
    999, 'ALAMI', 'Mohammed', 'malami@email.ma', 
    '25 Rue Hassan II, Quartier Agdal, Rabat', 
    'AB123456', '0661234567',
    1, -- type_piece_identite_id (CIN)
    1, -- partie_lesee_id = 1 (il est la partie lésée)  
    1  -- qualite_reclamant_id
);

-- Réclamation directe de Mohammed ALAMI
INSERT INTO reclamation.reclamation (
    id, reclamation_type, reclamant_id, motif_id, description,
    actif, created_at, updated_at, profile_id
) VALUES (
    999, 'NORMALE', 999, 1, 
    'Ma facture d''eau du mois de décembre 2025 indique une consommation de 150 m³ alors que je n''étais pas présent tout le mois. La consommation habituelle de mon domicile est d''environ 15 m³ par mois. Je demande une vérification du compteur et un réajustement de la facture.',
    true, NOW(), NOW(), 1
);

-- 2. AVOCAT (Partie lésée = son client Mohammed ALAMI)  
INSERT INTO reclamant.reclamant (
    id, nom, prenom, adresse_email, adresse_postale,
    numero_piece_identite, numero_telephone,
    nom_prenom_lesee, numero_piece_identite_lesee,
    type_piece_identite_id, type_piece_identite_lesee_id,
    partie_lesee_id, qualite_reclamant_id
) VALUES (
    998, 'BENALI', 'Fatima', 'f.benali@avocat.ma',
    '12 Boulevard Mohammed V, Centre-ville, Casablanca',
    'CD789012', '0662345678',
    'Mohammed ALAMI', 'AB123456', -- CIN du client (partie lésée)
    1, 1, -- types pièce identité
    2, -- partie_lesee_id = 2 (représente quelqu'un d'autre)
    2  -- qualite_reclamant_id (avocat)
);

-- Réclamation de l'avocat pour son client Mohammed ALAMI
INSERT INTO reclamation.reclamation (
    id, reclamation_type, reclamant_id, motif_id, description,
    actif, created_at, updated_at, profile_id
) VALUES (
    998, 'NORMALE', 998, 1,
    'La facture d''eau de mon client du mois de décembre 2025 indique une consommation de 150 m³ alors qu''il n''était pas présent tout le mois. La consommation habituelle de son domicile est d''environ 15 m³ par mois. Nous demandons une vérification du compteur et un réajustement de la facture.',
    true, NOW() + INTERVAL '1 hour', NOW() + INTERVAL '1 hour', 1
);

-- Vérification des données insérées
SELECT 
    r.id as reclamation_id,
    rec.nom || ' ' || rec.prenom as reclamant,
    CASE 
        WHEN rec.partie_lesee_id = 1 THEN 'Direct (' || rec.numero_piece_identite || ')'
        ELSE 'Avocat (client: ' || rec.numero_piece_identite_lesee || ')'
    END as type_reclamation,
    r.description,
    r.created_at
FROM reclamation.reclamation r
JOIN reclamant.reclamant rec ON r.reclamant_id = rec.id
WHERE r.id IN (998, 999)
ORDER BY r.created_at;