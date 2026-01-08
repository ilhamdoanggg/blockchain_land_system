#!/bin/bash
# backup-advanced.sh

set -euo pipefail  # Strict error handling

# Configuration
readonly BACKUP_ROOT="/backups"
readonly DATE=$(date +%Y%m%d_%H%M%S)
readonly LOG_FILE="$BACKUP_ROOT/backup.log"
readonly RETENTION_DAYS=7
readonly RETENTION_WEEKS=4
readonly RETENTION_MONTHS=12

# Database connections
readonly MAIN_DB_HOST="land_main_db"
readonly MAIN_DB_NAME="blockchain_land_system"
readonly MAIN_DB_USER="land_admin"
readonly MAIN_DB_PASS="${DB_PASSWORD}"

readonly BLOCKCHAIN_DB_HOST="blockchain_db"
readonly BLOCKCHAIN_DB_NAME="blockchain_analytics"
readonly BLOCKCHAIN_DB_USER="blockchain_user"
readonly BLOCKCHAIN_DB_PASS="${BLOCKCHAIN_DB_PASSWORD}"

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Error handling function
error_exit() {
    log "ERROR: $1"
    exit 1
}

# Check required environment variables
check_variables() {
    if [[ -z "$MAIN_DB_PASS" || -z "$BLOCKCHAIN_DB_PASS" ]]; then
        error_exit "Database passwords not set in environment variables"
    fi
}

# Wait for database to be ready
wait_for_db() {
    local host=$1 user=$2 db=$3
    local max_attempts=30 attempt=1

    log "Waiting for database $db on $host..."

    while [ $attempt -le $max_attempts ]; do
        if PGPASSWORD="$MAIN_DB_PASS" pg_isready -h "$host" -U "$user" -d "$db"; then
            log "Database $db is ready"
            return 0
        fi
        log "Attempt $attempt/$max_attempts: Database not ready, waiting..."
        sleep 2
        ((attempt++))
    done

    error_exit "Database $db not ready after $max_attempts attempts"
}

# Create directory structure
setup_directories() {
    mkdir -p "$BACKUP_ROOT/daily" "$BACKUP_ROOT/weekly" "$BACKUP_ROOT/monthly" \
             "$BACKUP_ROOT/logs" "$BACKUP_ROOT/temp"
    log "Backup directories created"
}

# Backup single database
backup_database() {
    local host=$1 user=$2 pass=$3 db=$4 output_file=$5

    log "Backing up $db to $output_file"

    if ! PGPASSWORD="$pass" pg_dump \
        -h "$host" \
        -U "$user" \
        -d "$db" \
        -F c \
        -b \
        -v \
        -f "$output_file" 2>> "$LOG_FILE"; then
        error_exit "Failed to backup $db"
    fi

    # Verify backup file
    if [[ ! -f "$output_file" || $(stat -f%z "$output_file" 2>/dev/null || stat -c%s "$output_file") -lt 1024 ]]; then
        error_exit "Backup file for $db is too small or missing"
    fi

    log "✓ Successfully backed up $db ($(du -h "$output_file" | cut -f1))"
}

# Create backup
create_backups() {
    local main_backup="$BACKUP_ROOT/daily/land_main_$DATE.dump"
    local blockchain_backup="$BACKUP_ROOT/daily/blockchain_$DATE.dump"

    # Backup main database
    backup_database "$MAIN_DB_HOST" "$MAIN_DB_USER" "$MAIN_DB_PASS" "$MAIN_DB_NAME" "$main_backup"

    # Backup blockchain database
    backup_database "$BLOCKCHAIN_DB_HOST" "$BLOCKCHAIN_DB_USER" "$BLOCKCHAIN_DB_PASS" "$BLOCKCHAIN_DB_NAME" "$blockchain_backup"

    # Create weekly backup on Sundays
    if [ $(date +%u) -eq 7 ]; then
        log "Creating weekly backup..."
        cp "$main_backup" "$BACKUP_ROOT/weekly/land_main_$DATE.dump"
        cp "$blockchain_backup" "$BACKUP_ROOT/weekly/blockchain_$DATE.dump"
    fi

    # Create monthly backup on 1st of month
    if [ $(date +%d) -eq 01 ]; then
        log "Creating monthly backup..."
        cp "$main_backup" "$BACKUP_ROOT/monthly/land_main_$DATE.dump"
        cp "$blockchain_backup" "$BACKUP_ROOT/monthly/blockchain_$DATE.dump"
    fi
}

# Cleanup old backups
cleanup_backups() {
    log "Cleaning up old backups..."

    # Daily backups - keep 7 days
    find "$BACKUP_ROOT/daily" -name "*.dump" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true

    # Weekly backups - keep 4 weeks
    find "$BACKUP_ROOT/weekly" -name "*.dump" -mtime +$((RETENTION_DAYS * RETENTION_WEEKS)) -delete 2>/dev/null || true

    # Monthly backups - keep 12 months
    find "$BACKUP_ROOT/monthly" -name "*.dump" -mtime +$((RETENTION_DAYS * RETENTION_MONTHS)) -delete 2>/dev/null || true

    # Cleanup old logs (keep 30 days)
    find "$BACKUP_ROOT" -name "*.log" -mtime +30 -delete 2>/dev/null || true

    log "Cleanup completed"
}

# Main execution
main() {
    log "=== Starting Blockchain Land System Backup ==="

    check_variables
    setup_directories
    wait_for_db "$MAIN_DB_HOST" "$MAIN_DB_USER" "$MAIN_DB_NAME"
    wait_for_db "$BLOCKCHAIN_DB_HOST" "$BLOCKCHAIN_DB_USER" "$BLOCKCHAIN_DB_NAME"
    create_backups
    cleanup_backups

    log "=== Backup completed successfully ==="
}

# Run main function
main "$@"
