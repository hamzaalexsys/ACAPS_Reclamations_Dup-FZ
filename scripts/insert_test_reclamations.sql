-- Test Data for process_existing_reclamations.py
-- This script inserts test reclamations with various statuses
-- Uses existing status IDs from your database

-- Existing status IDs being used:
--   ID 1: "Réclamation nouvelle" (ACAPS) - OPEN
--   ID 2: "En cours de traitement - consulté" (ACAPS) - OPEN  
--   ID 3: "En cours de traitement - attribuée" (ACAPS) - OPEN
--   ID 10: "Clôturée" (ACAPS) - CLOSED
--   ID 11: "Réouverte" (ACAPS) - OPEN

-- Note: If you need the "classée" statuses for testing exclusion, add them manually:
-- INSERT INTO reclamation.status (id, created_at, updated_at, actif, libelle, contexte)
-- VALUES 
--     (23, NOW(), NOW(), TRUE, 'classée - hors attribution', 'ACAPS'),
--     (24, NOW(), NOW(), TRUE, 'classée - dossier incomplet', 'ACAPS'),
--     (25, NOW(), NOW(), TRUE, 'classée - Réclamation non fondée', 'ACAPS');

-- Insert test reclamations that SHOULD BE PROCESSED (with open statuses)
INSERT INTO reclamation.reclamation (
    id, reclamation_type, created_at, updated_at, actif, 
    description, reference_reclamation
)
VALUES 
    -- Similar reclamations about water quality
    (1001, 'ECRITE', NOW() - INTERVAL '10 days', NOW(), TRUE, 
     'Problème de qualité de l''eau potable dans mon quartier. L''eau a un goût étrange et une odeur désagréable.', 
     'REC-2025-1001'),
    
    (1002, 'ECRITE', NOW() - INTERVAL '9 days', NOW(), TRUE, 
     'Qualité de l''eau préoccupante. Goût bizarre et odeur suspecte depuis quelques jours dans notre zone.', 
     'REC-2025-1002'),
    
    (1003, 'ECRITE', NOW() - INTERVAL '8 days', NOW(), TRUE, 
     'L''eau du robinet sent mauvais et a un goût étrange. Impossible de la consommer.', 
     'REC-2025-1003'),
    
    -- Similar reclamations about billing
    (1004, 'ECRITE', NOW() - INTERVAL '7 days', NOW(), TRUE, 
     'Facture d''eau excessive ce mois-ci. Montant anormal de 5000 DH alors que ma consommation est stable.', 
     'REC-2025-1004'),
    
    (1005, 'ECRITE', NOW() - INTERVAL '6 days', NOW(), TRUE, 
     'Ma facture est beaucoup trop élevée ce mois. 4800 DH pour une consommation habituelle. Erreur de compteur?', 
     'REC-2025-1005'),
    
    -- Unique reclamation about water pressure
    (1006, 'ECRITE', NOW() - INTERVAL '5 days', NOW(), TRUE, 
     'Pression d''eau très faible dans mon appartement au 5ème étage. Impossible de prendre une douche correctement.', 
     'REC-2025-1006'),
    
    -- Unique reclamation about service
    (1007, 'ECRITE', NOW() - INTERVAL '4 days', NOW(), TRUE, 
     'Délai de réponse trop long pour ma demande de branchement. Cela fait 3 mois que j''attends.', 
     'REC-2025-1007');

-- Set open statuses for processable reclamations (using existing status IDs)
INSERT INTO reclamation.status_history (
    id, created_at, updated_at, contexte, current, reclamation_id, status_id
)
VALUES 
    (2001, NOW(), NOW(), 'ACAPS', TRUE, 1001, 2),  -- En cours de traitement - consulté
    (2002, NOW(), NOW(), 'ACAPS', TRUE, 1002, 3),  -- En cours de traitement - attribuée
    (2003, NOW(), NOW(), 'ACAPS', TRUE, 1003, 1),  -- Réclamation nouvelle
    (2004, NOW(), NOW(), 'ACAPS', TRUE, 1004, 2),  -- En cours de traitement - consulté
    (2005, NOW(), NOW(), 'ACAPS', TRUE, 1005, 11), -- Réouverte
    (2006, NOW(), NOW(), 'ACAPS', TRUE, 1006, 1),  -- Réclamation nouvelle
    (2007, NOW(), NOW(), 'ACAPS', TRUE, 1007, 3);  -- En cours de traitement - attribuée

-- Insert test reclamations that SHOULD NOT BE PROCESSED (with closed/classified statuses)
INSERT INTO reclamation.reclamation (
    id, reclamation_type, created_at, updated_at, actif, 
    description, reference_reclamation
)
VALUES 
    -- Closed reclamations (should be excluded)
    (2001, 'ECRITE', NOW() - INTERVAL '20 days', NOW(), TRUE, 
     'Fuite d''eau réparée. Merci pour votre intervention rapide.', 
     'REC-2025-2001'),
    
    (2002, 'ECRITE', NOW() - INTERVAL '19 days', NOW(), TRUE, 
     'Problème de compteur résolu suite à intervention technicien.', 
     'REC-2025-2002'),
    
    (2003, 'ECRITE', NOW() - INTERVAL '18 days', NOW(), TRUE, 
     'Demande hors du périmètre d''intervention de l''ACAPS.', 
     'REC-2025-2003'),
    
    (2004, 'ECRITE', NOW() - INTERVAL '17 days', NOW(), TRUE, 
     'Dossier incomplet malgré relances multiples.', 
     'REC-2025-2004'),
    
    (2005, 'ECRITE', NOW() - INTERVAL '16 days', NOW(), TRUE, 
     'Réclamation non fondée après vérification sur terrain.', 
     'REC-2025-2005');

-- Set closed/classified statuses (should be excluded from processing)
INSERT INTO reclamation.status_history (
    id, created_at, updated_at, contexte, current, reclamation_id, status_id
)
VALUES 
    (3001, NOW(), NOW(), 'ACAPS', TRUE, 2001, 10), -- Clôturée
    (3002, NOW(), NOW(), 'ACAPS', TRUE, 2002, 10), -- Clôturée
    (3003, NOW(), NOW(), 'ACAPS', TRUE, 2003, 23), -- classée - hors attribution (if exists)
    (3004, NOW(), NOW(), 'ACAPS', TRUE, 2004, 24), -- classée - dossier incomplet (if exists)
    (3005, NOW(), NOW(), 'ACAPS', TRUE, 2005, 25); -- classée - Réclamation non fondée (if exists)

-- NOTE: IDs 23, 24, 25 for "classée" statuses need to be created first if they don't exist.
-- If they don't exist, you can use status ID 10 (Clôturée) for all:
-- VALUES 
--     (3001, NOW(), NOW(), 'ACAPS', TRUE, 2001, 10),
--     (3002, NOW(), NOW(), 'ACAPS', TRUE, 2002, 10),
--     (3003, NOW(), NOW(), 'ACAPS', TRUE, 2003, 10),
--     (3004, NOW(), NOW(), 'ACAPS', TRUE, 2004, 10),
--     (3005, NOW(), NOW(), 'ACAPS', TRUE, 2005, 10);

-- Summary of test data
-- SHOULD BE PROCESSED (7 reclamations with open statuses):
--   - 1001, 1002, 1003: Similar water quality issues (should detect as duplicates)
--   - 1004, 1005: Similar billing issues (should detect as duplicates)
--   - 1006: Unique pressure issue
--   - 1007: Unique service issue
--
-- SHOULD NOT BE PROCESSED (5 reclamations with closed/classified statuses):
--   - 2001, 2002: Status = Clôturée (ID 10)
--   - 2003, 2004, 2005: Status = classée variants (IDs 23-25) or Clôturée (ID 10)

-- To verify the data:
SELECT 
    r.id,
    r.reference_reclamation,
    LEFT(r.description, 50) || '...' as description_preview,
    s.id as status_id,
    s.libelle as status,
    CASE 
        WHEN s.libelle ILIKE '%clôturée%' OR s.libelle ILIKE '%classée%' 
        THEN '❌ EXCLUDED'
        ELSE '✅ SHOULD PROCESS'
    END as processing_status
FROM reclamation.reclamation r
LEFT JOIN reclamation.status_history sh ON sh.reclamation_id = r.id AND sh.current = TRUE
LEFT JOIN reclamation.status s ON s.id = sh.status_id
WHERE r.id >= 1001
ORDER BY r.id;
