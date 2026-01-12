-- Migration: Add actif column to reclamation_matches table
-- Date: 2026-01-09
-- Description: Add actif boolean column to track whether a match is active

-- Add actif column with default value TRUE
ALTER TABLE public.reclamation_matches
ADD COLUMN IF NOT EXISTS actif BOOLEAN NOT NULL DEFAULT TRUE;

-- Create index on actif for better query performance
CREATE INDEX IF NOT EXISTS idx_reclamation_matches_actif
ON public.reclamation_matches(actif);

-- Create composite index for common query patterns
CREATE INDEX IF NOT EXISTS idx_reclamation_matches_status_actif
ON public.reclamation_matches(match_status, actif);
