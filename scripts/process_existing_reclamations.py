#!/usr/bin/env python
"""
Process existing reclamations from database migration.

This script processes all existing reclamations that were created before
the duplicate detection pipeline was implemented. It:
1. Excludes reclamations with closed/classified statuses
2. Processes in batches for memory efficiency
3. Creates embeddings and detects duplicates
4. Applies the mother-child hierarchy to reclamation_matches

Usage:
    python scripts/process_existing_reclamations.py              # Process all
    python scripts/process_existing_reclamations.py --dry-run    # Show what would be processed
    python scripts/process_existing_reclamations.py --limit 100  # Process max 100 records
    python scripts/process_existing_reclamations.py --batch-size 25  # Custom batch size
"""

import argparse
import logging
import sys
from pathlib import Path
from typing import Optional
from datetime import datetime

# Add parent directory to path for imports
sys.path.insert(0, str(Path(__file__).parent.parent))

from src.config import get_config
from src.database import DatabasePool, get_db_pool
from src.duplicate_detector import DuplicateDetector

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


class ExistingReclamationProcessor:
    """Processes existing reclamations from database migration."""
    
    def __init__(
        self,
        batch_size: int = 50,
        limit: Optional[int] = None,
        dry_run: bool = False
    ):
        self.batch_size = batch_size
        self.limit = limit
        self.dry_run = dry_run
        self._pool = get_db_pool()
        self._detector = DuplicateDetector()
    
    def get_unprocessed_reclamations(self) -> list[int]:
        """
        Get all reclamations that haven't been processed yet.
        Excludes reclamations with closed/classified statuses.
        
        Returns:
            List of reclamation IDs.
        """
        query = """
            WITH excluded_statuses AS (
                SELECT UNNEST(ARRAY[
                    'clôturée',
                    'classée - hors attribution',
                    'classée - dossier incomplet',
                    'classée - Réclamation non fondée'
                ]) AS libelle
            ),
            -- Find all reclamations that have EVER had an excluded status
            reclamations_with_excluded_status AS (
                SELECT DISTINCT sh.reclamation_id
                FROM reclamation.status_history sh
                JOIN reclamation.status s ON s.id = sh.status_id
                WHERE LOWER(s.libelle) IN (SELECT LOWER(libelle) FROM excluded_statuses)
            )
            SELECT r.id
            FROM reclamation.reclamation r
            LEFT JOIN public.reclamation_matches rm 
                ON rm.matched_reclamation_id = r.id 
                AND rm.actif = TRUE
            -- Exclude reclamations that have EVER had an excluded status
            LEFT JOIN reclamations_with_excluded_status excluded_recs 
                ON excluded_recs.reclamation_id = r.id
            WHERE 
                rm.id IS NULL  -- Not processed yet
                AND r.actif = TRUE  -- Active reclamation
                -- Exclude if reclamation has EVER had an excluded status (strict mode)
                AND excluded_recs.reclamation_id IS NULL
            ORDER BY r.created_at ASC
        """
        
        if self.limit:
            query += f" LIMIT {self.limit}"
        
        with self._pool.get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(query)
                return [row[0] for row in cur.fetchall()]
    
    def process_batch(self, reclamation_ids: list[int]) -> dict:
        """
        Process a batch of reclamations.
        
        Args:
            reclamation_ids: List of reclamation IDs to process.
        
        Returns:
            Dictionary with processing statistics.
        """
        stats = {
            'processed': 0,
            'duplicates': 0,
            'for_review': 0,
            'unique': 0,
            'errors': 0
        }
        
        for rec_id in reclamation_ids:
            try:
                result = self._detector.process_reclamation(rec_id)
                stats['processed'] += 1
                
                if result.is_duplicate:
                    stats['duplicates'] += 1
                elif result.action.value == 'FLAG_FOR_REVIEW':
                    stats['for_review'] += 1
                elif result.action.value == 'NO_ACTION':
                    stats['unique'] += 1
                
                if stats['processed'] % 10 == 0:
                    logger.info(f"Progress: {stats['processed']} reclamations processed")
                
            except Exception as e:
                logger.error(f"Error processing reclamation {rec_id}: {e}")
                stats['errors'] += 1
        
        return stats
    
    def run(self):
        """Main processing loop."""
        logger.info("=== Starting Existing Reclamation Processing ===")
        logger.info(f"Batch size: {self.batch_size}")
        logger.info(f"Limit: {self.limit or 'None'}")
        logger.info(f"Dry run: {self.dry_run}")
        
        # Get unprocessed reclamations
        logger.info("Fetching unprocessed reclamations...")
        reclamation_ids = self.get_unprocessed_reclamations()
        total_count = len(reclamation_ids)
        
        logger.info(f"Found {total_count} unprocessed reclamations")
        
        if self.dry_run:
            logger.info("DRY RUN - No changes will be made")
            logger.info(f"Would process reclamations: {reclamation_ids[:20]}..." if total_count > 20 else f"Would process: {reclamation_ids}")
            return
        
        if total_count == 0:
            logger.info("No reclamations to process!")
            return
        
        # Process in batches
        overall_stats = {
            'processed': 0,
            'duplicates': 0,
            'for_review': 0,
            'unique': 0,
            'errors': 0
        }
        
        start_time = datetime.now()
        
        for i in range(0, total_count, self.batch_size):
            batch = reclamation_ids[i:i + self.batch_size]
            batch_num = (i // self.batch_size) + 1
            total_batches = (total_count + self.batch_size - 1) // self.batch_size
            
            logger.info(f"\n=== Processing Batch {batch_num}/{total_batches} ({len(batch)} reclamations) ===")
            
            batch_stats = self.process_batch(batch)
            
            # Update overall stats
            for key in overall_stats:
                overall_stats[key] += batch_stats[key]
            
            logger.info(f"Batch {batch_num} complete: {batch_stats}")
        
        # Final report
        end_time = datetime.now()
        duration = (end_time - start_time).total_seconds()
        
        logger.info("\n=== Processing Complete ===")
        logger.info(f"Total processed: {overall_stats['processed']}")
        logger.info(f"  - Duplicates: {overall_stats['duplicates']}")
        logger.info(f"  - For review: {overall_stats['for_review']}")
        logger.info(f"  - Unique: {overall_stats['unique']}")
        logger.info(f"  - Errors: {overall_stats['errors']}")
        logger.info(f"Duration: {duration:.2f} seconds")
        logger.info(f"Average: {duration / max(overall_stats['processed'], 1):.2f} sec/reclamation")


def main():
    parser = argparse.ArgumentParser(
        description='Process existing reclamations from database migration'
    )
    parser.add_argument(
        '--batch-size',
        type=int,
        default=50,
        help='Number of reclamations to process in each batch (default: 50)'
    )
    parser.add_argument(
        '--limit',
        type=int,
        default=None,
        help='Maximum number of reclamations to process (default: all)'
    )
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='Show what would be processed without making changes'
    )
    
    args = parser.parse_args()
    
    processor = ExistingReclamationProcessor(
        batch_size=args.batch_size,
        limit=args.limit,
        dry_run=args.dry_run
    )
    
    try:
        processor.run()
    except KeyboardInterrupt:
        logger.info("\nProcessing interrupted by user")
    except Exception as e:
        logger.error(f"Processing failed: {e}", exc_info=True)
        sys.exit(1)


if __name__ == "__main__":
    main()
